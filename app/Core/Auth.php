<?php

declare(strict_types=1);

namespace App\Core;

use PDO;

final class Auth
{
    public static function bearerToken(): ?string
    {
        $header = $_SERVER['HTTP_AUTHORIZATION']
            ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION']
            ?? $_SERVER['Authorization']
            ?? '';
        if ($header === '' && function_exists('getallheaders')) {
            foreach (getallheaders() ?: [] as $name => $value) {
                if (strcasecmp((string) $name, 'Authorization') === 0) {
                    $header = (string) $value;
                    break;
                }
            }
        }
        return preg_match('/^Bearer\s+(.+)$/i', (string) $header, $match)
            ? trim($match[1])
            : null;
    }

    public static function user(): ?array
    {
        $token = self::bearerToken();
        if ($token === null) {
            return null;
        }
        $query = Database::connection()->prepare(
            'SELECT u.id, u.name, u.email FROM api_tokens t JOIN users u ON u.id = t.user_id WHERE t.token_hash = ? AND t.expires_at > NOW() LIMIT 1'
        );
        $query->execute([hash('sha256', $token)]);
        return $query->fetch() ?: null;
    }

    public static function requireUser(): array
    {
        $user = self::user();
        if (!$user) {
            Response::error('Authentication required. Please log in.', 401);
        }
        return $user;
    }

    public static function issueToken(int $userId): string
    {
        $plain = bin2hex(random_bytes(32));
        $days = max(1, (int) Config::get('API_TOKEN_TTL_DAYS', '30'));
        $expiresAt = (new \DateTimeImmutable())->modify("+{$days} days")->format('Y-m-d H:i:s');
        $query = Database::connection()->prepare('INSERT INTO api_tokens (user_id, token_hash, expires_at) VALUES (?, ?, ?)');
        $query->execute([$userId, hash('sha256', $plain), $expiresAt]);
        return $plain;
    }
}
