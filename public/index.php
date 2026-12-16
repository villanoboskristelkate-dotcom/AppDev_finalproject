<?php

declare(strict_types=1);

use App\Controllers\ApiController;
use App\Core\Config;
use App\Core\Response;

spl_autoload_register(static function (string $class): void {
    $prefix = 'App\\';
    if (!str_starts_with($class, $prefix)) return;
    $file = dirname(__DIR__) . '/app/' . str_replace('\\', '/', substr($class, strlen($prefix))) . '.php';
    if (is_file($file)) require $file;
});

Config::load(dirname(__DIR__) . '/.env');
$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
$basePath = rtrim(Config::get('APP_BASE_PATH', dirname($_SERVER['SCRIPT_NAME'] ?? '/') ?: '') ?? '', '/');
if ($basePath !== '' && str_starts_with($path, $basePath)) $path = substr($path, strlen($basePath)) ?: '/';
$path = '/' . ltrim($path, '/');

header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Headers: Authorization, Content-Type, Accept');
header('Access-Control-Allow-Methods: GET, POST, PUT, PATCH, DELETE, OPTIONS');
if (strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

if (str_starts_with($path, '/api/')) {
    try {
        (new ApiController())->dispatch($path, strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET'));
    } catch (Throwable $error) {
        error_log((string) $error);
        $debug = Config::get('APP_DEBUG', 'false') === 'true';
        Response::error($debug ? $error->getMessage() : 'An unexpected server error occurred.', 500);
    }
}

$assetBase = $basePath . '/public';
require dirname(__DIR__) . '/app/Views/home.php';
