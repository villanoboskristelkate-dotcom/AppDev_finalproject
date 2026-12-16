<?php

declare(strict_types=1);

namespace App\Controllers;

use App\Core\Auth;
use App\Core\Config;
use App\Core\Database;
use App\Core\Response;
use PDO;
use Throwable;

final class ApiController
{
    public function dispatch(string $path, string $method): never
    {
        $parts = array_values(array_filter(explode('/', trim(substr($path, strlen('/api/v1')), '/')), 'strlen'));
        $resource = $parts[0] ?? '';
        $id = isset($parts[1]) && ctype_digit($parts[1]) ? (int) $parts[1] : null;
        $db = Database::connection();

        if ($resource === 'health' && $method === 'GET') {
            Response::success(['status' => 'ok'], 'MindMender API is ready.');
        }
        if ($resource === 'auth') {
            $action = $parts[1] ?? '';
            if ($action === 'register' && $method === 'POST') $this->register($db);
            if ($action === 'login' && $method === 'POST') $this->login($db);
            if ($action === 'logout' && $method === 'POST') $this->logout($db);
            if ($action === 'me' && $method === 'GET') Response::success(Auth::requireUser());
        }

        if ($resource === 'categories') {
            if ($method === 'GET') {
                $kind = $_GET['kind'] ?? null;
                $sql = 'SELECT id, name, slug, kind, description, created_at FROM categories';
                $statement = $kind ? $db->prepare($sql . ' WHERE kind = ? ORDER BY name') : $db->query($sql . ' ORDER BY name');
                $kind ? $statement->execute([$kind]) : null;
                Response::success($statement->fetchAll());
            }
            if ($method === 'POST') $this->createCategory($db);
            if ($id && in_array($method, ['PUT', 'PATCH'], true)) $this->updateCategory($db, $id);
            if ($id && $method === 'DELETE') {
                Auth::requireUser();
                $statement = $db->prepare('DELETE FROM categories WHERE id = ?');
                $statement->execute([$id]);
                if (!$statement->rowCount()) Response::error('Category not found.', 404);
                Response::success(null, 'Category deleted.');
            }
        }

        if ($resource === 'breathing' && $method === 'GET') {
            $statement = $db->query('SELECT b.id, b.title, b.description, b.inhale_seconds, b.hold_seconds, b.exhale_seconds, b.rounds, c.name AS category FROM breathing_exercises b LEFT JOIN categories c ON c.id = b.category_id WHERE b.is_active = 1 ORDER BY b.title');
            Response::success($statement->fetchAll());
        }
        if ($resource === 'affirmations' && $method === 'GET') {
            if (($parts[1] ?? '') === 'daily') {
                $statement = $db->query('SELECT id, text FROM affirmations WHERE is_active = 1 ORDER BY RAND() LIMIT 1');
                Response::success($statement->fetch() ?: ['id' => null, 'text' => 'Take a gentle moment for yourself today.']);
            }
            $statement = $db->query('SELECT a.id, a.text, c.name AS category FROM affirmations a LEFT JOIN categories c ON c.id = a.category_id WHERE a.is_active = 1 ORDER BY a.id DESC');
            Response::success($statement->fetchAll());
        }
        if ($resource === 'sounds' && $method === 'GET') {
            if (in_array(($parts[1] ?? ''), [
                'calm-tone', 'gentle-rain', 'slow-ocean-waves', 'brown-noise', 'pink-noise',
                'fan-hum', 'flowing-stream', 'night-crickets', 'crackling-fireplace',
            ], true)) {
                $this->calmTone($parts[1] === 'calm-tone' ? 'gentle-rain' : $parts[1]);
            }
            $statement = $db->query('SELECT s.id, s.title, s.description, s.audio_url, s.duration_seconds, c.name AS category FROM sound_tracks s LEFT JOIN categories c ON c.id = s.category_id WHERE s.is_active = 1 ORDER BY s.title');
            $sounds = $statement->fetchAll();
            $baseUrl = $this->publicBaseUrl();
            foreach ($sounds as &$sound) {
                $slug = trim((string) $sound['audio_url'], '/');
                if (str_starts_with($slug, 'sounds/')) {
                    $soundSlug = substr($slug, strlen('sounds/'));
                    $sound['audio_url'] = $baseUrl . '/api/v1/sounds/' . $soundSlug;
                }
            }
            unset($sound);
            Response::success($sounds);
        }
        if ($resource === 'journal') $this->journal($db, $method, $id);

        Response::error('Endpoint not found.', 404);
    }

    private function register(PDO $db): never
    {
        $body = $this->body();
        $name = trim((string) ($body['name'] ?? ''));
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $password = (string) ($body['password'] ?? '');
        if ($name === '' || mb_strlen($name) > 120 || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) < 8) {
            Response::error('Enter a name, valid email, and password with at least 8 characters.', 422);
        }
        try {
            $statement = $db->prepare('INSERT INTO users (name, email, password_hash) VALUES (?, ?, ?)');
            $statement->execute([$name, $email, password_hash($password, PASSWORD_DEFAULT)]);
        } catch (\PDOException $error) {
            if ((string) $error->getCode() === '23000') Response::error('An account with that email already exists.', 409);
            throw $error;
        }
        $user = ['id' => (int) $db->lastInsertId(), 'name' => $name, 'email' => $email];
        Response::success(['user' => $user, 'token' => Auth::issueToken($user['id'])], 'Account created.', 201);
    }

    private function login(PDO $db): never
    {
        $body = $this->body();
        $email = strtolower(trim((string) ($body['email'] ?? '')));
        $statement = $db->prepare('SELECT id, name, email, password_hash FROM users WHERE email = ? LIMIT 1');
        $statement->execute([$email]);
        $user = $statement->fetch();
        if (!$user || !password_verify((string) ($body['password'] ?? ''), $user['password_hash'])) {
            Response::error('Email or password is incorrect.', 401);
        }
        $token = Auth::issueToken((int) $user['id']);
        unset($user['password_hash']);
        $user['id'] = (int) $user['id'];
        Response::success(['user' => $user, 'token' => $token], 'Welcome back.');
    }

    private function logout(PDO $db): never
    {
        $token = Auth::bearerToken();
        if ($token !== null) {
            $statement = $db->prepare('DELETE FROM api_tokens WHERE token_hash = ?');
            $statement->execute([hash('sha256', $token)]);
        }
        Response::success(null, 'Logged out.');
    }

    private function createCategory(PDO $db): never
    {
        Auth::requireUser();
        $body = $this->body();
        [$name, $slug, $kind, $description] = $this->categoryFields($body);
        $statement = $db->prepare('INSERT INTO categories (name, slug, kind, description) VALUES (?, ?, ?, ?)');
        try {
            $statement->execute([$name, $slug, $kind, $description]);
        } catch (\PDOException $error) {
            if ((string) $error->getCode() === '23000') Response::error('That category slug is already in use.', 409);
            throw $error;
        }
        Response::success(['id' => (int) $db->lastInsertId(), 'name' => $name, 'slug' => $slug, 'kind' => $kind, 'description' => $description], 'Category created.', 201);
    }

    private function updateCategory(PDO $db, int $id): never
    {
        Auth::requireUser();
        $body = $this->body();
        $statement = $db->prepare('SELECT id, name, slug, kind, description FROM categories WHERE id = ?');
        $statement->execute([$id]);
        $current = $statement->fetch();
        if (!$current) Response::error('Category not found.', 404);
        $fields = array_merge($current, $body);
        if (array_key_exists('name', $body) && !array_key_exists('slug', $body)) {
            unset($fields['slug']);
        }
        [$name, $slug, $kind, $description] = $this->categoryFields($fields);
        try {
            $update = $db->prepare('UPDATE categories SET name = ?, slug = ?, kind = ?, description = ? WHERE id = ?');
            $update->execute([$name, $slug, $kind, $description, $id]);
        } catch (\PDOException $error) {
            if ((string) $error->getCode() === '23000') Response::error('That category slug is already in use.', 409);
            throw $error;
        }
        Response::success(['id' => $id, 'name' => $name, 'slug' => $slug, 'kind' => $kind, 'description' => $description], 'Category updated.');
    }

    private function categoryFields(array $body): array
    {
        $name = trim((string) ($body['name'] ?? ''));
        $slug = strtolower(trim((string) ($body['slug'] ?? preg_replace('/[^a-z0-9]+/i', '-', $name)), '-'));
        $kind = (string) ($body['kind'] ?? '');
        $description = trim((string) ($body['description'] ?? '')) ?: null;
        if ($name === '' || mb_strlen($name) > 80 || !preg_match('/^[a-z0-9]+(?:-[a-z0-9]+)*$/', $slug) || !in_array($kind, ['breathing', 'affirmation', 'sound'], true)) {
            Response::error('Provide a name, URL-friendly slug, and kind (breathing, affirmation, or sound).', 422);
        }
        return [$name, $slug, $kind, $description];
    }

    private function journal(PDO $db, string $method, ?int $id): never
    {
        $user = Auth::requireUser();
        $userId = (int) $user['id'];
        if ($method === 'GET') {
            if ($id) {
                $statement = $db->prepare('SELECT id, mood, entry_text, entry_date, created_at, updated_at FROM journal_entries WHERE id = ? AND user_id = ?');
                $statement->execute([$id, $userId]);
                $entry = $statement->fetch();
                if (!$entry) Response::error('Journal entry not found.', 404);
                Response::success($entry);
            }
            $statement = $db->prepare('SELECT id, mood, entry_text, entry_date, created_at, updated_at FROM journal_entries WHERE user_id = ? ORDER BY entry_date DESC, id DESC');
            $statement->execute([$userId]);
            Response::success($statement->fetchAll());
        }
        if ($method === 'POST') {
            $body = $this->journalFields($this->body());
            $statement = $db->prepare('INSERT INTO journal_entries (user_id, mood, entry_text, entry_date) VALUES (?, ?, ?, ?)');
            $statement->execute([$userId, $body['mood'], $body['entry_text'], $body['entry_date']]);
            Response::success(['id' => (int) $db->lastInsertId()] + $body, 'Journal entry saved.', 201);
        }
        if ($id && in_array($method, ['PUT', 'PATCH'], true)) {
            $statement = $db->prepare('SELECT mood, entry_text, entry_date FROM journal_entries WHERE id = ? AND user_id = ?');
            $statement->execute([$id, $userId]);
            $current = $statement->fetch();
            if (!$current) Response::error('Journal entry not found.', 404);
            $body = $this->journalFields(array_merge($current, $this->body()));
            $update = $db->prepare('UPDATE journal_entries SET mood = ?, entry_text = ?, entry_date = ? WHERE id = ? AND user_id = ?');
            $update->execute([$body['mood'], $body['entry_text'], $body['entry_date'], $id, $userId]);
            Response::success(['id' => $id] + $body, 'Journal entry updated.');
        }
        if ($id && $method === 'DELETE') {
            $statement = $db->prepare('DELETE FROM journal_entries WHERE id = ? AND user_id = ?');
            $statement->execute([$id, $userId]);
            if (!$statement->rowCount()) Response::error('Journal entry not found.', 404);
            Response::success(null, 'Journal entry deleted.');
        }
        Response::error('Method not allowed for journal endpoint.', 405);
    }

    private function journalFields(array $body): array
    {
        $mood = (string) ($body['mood'] ?? '');
        $text = trim((string) ($body['entry_text'] ?? ''));
        $date = (string) ($body['entry_date'] ?? date('Y-m-d'));
        $validDate = preg_match('/^(\d{4})-(\d{2})-(\d{2})$/', $date, $dateParts)
            && checkdate((int) $dateParts[2], (int) $dateParts[3], (int) $dateParts[1]);
        if (!in_array($mood, ['great', 'good', 'okay', 'low', 'stressed'], true) || $text === '' || mb_strlen($text) > 5000 || !$validDate) {
            Response::error('Choose a valid mood, write a journal entry, and provide a date in YYYY-MM-DD format.', 422);
        }
        return ['mood' => $mood, 'entry_text' => $text, 'entry_date' => $date];
    }

    private function calmTone(string $kind = 'gentle-rain'): never
    {
        $sampleRate = 22050;
        $seconds = 10;
        $sampleCount = $sampleRate * $seconds;
        $dataLength = $sampleCount * 2;
        $audio = '';
        $noiseSeed = 0x6d2b79f5;
        $brown = 0.0;
        $pinkB0 = 0.0;
        $pinkB1 = 0.0;
        $pinkB2 = 0.0;
        $pinkB3 = 0.0;
        $pinkB4 = 0.0;
        $pinkB5 = 0.0;
        $pinkB6 = 0.0;

        for ($sampleIndex = 0; $sampleIndex < $sampleCount; $sampleIndex++) {
            $time = $sampleIndex / $sampleRate;
            $fadeIn = min(1.0, $time / 0.8);
            $fadeOut = min(1.0, ($seconds - $time) / 1.2);
            $envelope = min($fadeIn, $fadeOut);

            $noiseSeed ^= $noiseSeed << 13;
            $noiseSeed ^= $noiseSeed >> 17;
            $noiseSeed ^= $noiseSeed << 5;
            $white = ((($noiseSeed & 0xffffffff) / 2147483648.0) - 1.0);

            switch ($kind) {
                case 'slow-ocean-waves':
                    $wave = 0.45 + 0.55 * (0.5 + 0.5 * sin(2 * M_PI * 0.09 * $time));
                    $wash = $white * (0.10 + 0.13 * $wave);
                    $roll = sin(2 * M_PI * 0.09 * $time) * 0.13;
                    $sample = ($wash + $roll) * $envelope;
                    break;
                case 'brown-noise':
                    $brown = ($brown + 0.018 * $white) / 1.018;
                    $sample = $brown * 3.2 * $envelope;
                    break;
                case 'pink-noise':
                    $pinkB0 = 0.99886 * $pinkB0 + $white * 0.0555179;
                    $pinkB1 = 0.99332 * $pinkB1 + $white * 0.0750759;
                    $pinkB2 = 0.96900 * $pinkB2 + $white * 0.1538520;
                    $pinkB3 = 0.86650 * $pinkB3 + $white * 0.3104856;
                    $pinkB4 = 0.55000 * $pinkB4 + $white * 0.5329522;
                    $pinkB5 = -0.7616 * $pinkB5 - $white * 0.0168980;
                    $pink = $pinkB0 + $pinkB1 + $pinkB2 + $pinkB3 + $pinkB4 + $pinkB5 + $pinkB6 + $white * 0.5362;
                    $pinkB6 = $white * 0.115926;
                    $sample = $pink * 0.11 * $envelope;
                    break;
                case 'fan-hum':
                    $sample = (0.20 * sin(2 * M_PI * 58 * $time)
                        + 0.12 * sin(2 * M_PI * 116 * $time)
                        + 0.08 * sin(2 * M_PI * 174 * $time)
                        + $white * 0.025) * $envelope;
                    break;
                case 'flowing-stream':
                    $highMask = abs(sin(2 * M_PI * 0.4 * $time));
                    $sample = ($white * (0.12 + 0.05 * $highMask)
                        + sin(2 * M_PI * 900 * $time) * $white * 0.018) * $envelope;
                    break;
                case 'night-crickets':
                    $chirpPhase = fmod($time, 0.75);
                    $chirp = ($chirpPhase < 0.38)
                        ? 0.5 + 0.5 * sin(2 * M_PI * 18 * $chirpPhase)
                        : 0.0;
                    $cricket = sin(2 * M_PI * 3800 * $time) * $chirp * 0.08;
                    $sample = ($cricket + $white * 0.008) * $envelope;
                    break;
                case 'crackling-fireplace':
                    $randomChance = abs(fmod(sin($sampleIndex * 12.9898) * 43758.5453, 1.0));
                    $crackle = $randomChance > 0.997 ? sin(2 * M_PI * 1800 * $time) * 0.30 * (1 - fmod($time, 0.08) / 0.08) : 0.0;
                    $sample = ($white * 0.018 + $crackle) * $envelope;
                    break;
                default:
                    $drop = sin(2 * M_PI * (90 + 25 * sin(2 * M_PI * 0.13 * $time)) * $time);
                    $sample = ($white * (0.055 + 0.025 * sin(2 * M_PI * 0.23 * $time))
                        + $drop * 0.025) * $envelope;
                    break;
            }

            $sample = max(-0.9, min(0.9, $sample));
            $value = (int) round($sample * 32767);
            $audio .= pack('v', $value & 0xffff);
        }

        header('Content-Type: audio/wav');
        header('Content-Length: ' . (36 + $dataLength));
        header('Cache-Control: public, max-age=86400');
        echo 'RIFF' . pack('V', 36 + $dataLength) . 'WAVEfmt '
            . pack('VvvVVvv', 16, 1, 1, $sampleRate, $sampleRate * 2, 2, 16)
            . 'data' . pack('V', $dataLength) . $audio;
        exit;
    }

    private function publicBaseUrl(): string
    {
        $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
        $host = $_SERVER['HTTP_HOST'] ?? 'localhost';
        $basePath = rtrim((string) Config::get('APP_BASE_PATH', ''), '/');
        return $scheme . '://' . $host . $basePath;
    }

    private function body(): array
    {
        $raw = file_get_contents('php://input') ?: '';
        $data = json_decode($raw, true);
        if (!is_array($data)) Response::error('Request body must be a JSON object.', 400);
        return $data;
    }
}
