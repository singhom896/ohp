<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * GET /dpdp-test - try the DPDP encryption helpers (app/Helpers/helpers.php)
 * from the browser. Local only (APP_ENV=local): anywhere else it is a 404,
 * because it would let anyone decrypt stored personal data.
 *
 *   /dpdp-test?action=encrypt&value=9876543210
 *   /dpdp-test?action=decrypt&value=eyJpdiI6...
 *   /dpdp-test?action=hash&value=ro@gmail.com
 *   /dpdp-test?action=all&value=9876543210   (encrypt, decrypt it back, hash)
 *   add &format=json for JSON
 */
class DpdpTestController extends Controller
{
    private const ACTIONS = ['all', 'encrypt', 'decrypt', 'hash'];

    public function __invoke(Request $request): Response
    {
        abort_unless(app()->environment('local'), 404);

        $action = in_array($request->query('action'), self::ACTIONS, true) ? $request->query('action') : 'all';
        $value = (string) $request->query('value', '');
        $result = $value === '' ? null : $this->run($action, $value);

        if ($request->query('format') === 'json') {
            return response(json_encode(['action' => $action, 'value' => $value, 'result' => $result], JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), 200, ['Content-Type' => 'application/json; charset=UTF-8']);
        }

        return response($this->page($action, $value, $result), 200, ['Content-Type' => 'text/html; charset=UTF-8']);
    }

    /** @return array<string, mixed> */
    private function run(string $action, string $value): array
    {
        switch ($action) {
            case 'encrypt':
                return ['encrypted' => encryptData($value)];
            case 'decrypt':
                $plain = decryptData($value);

                return ['decrypted' => $plain, 'was_encrypted' => $plain !== $value];
            case 'hash':
                return ['hash' => hashData($value)];
            default:
                $encrypted = encryptData($value);
                $decrypted = decryptData($encrypted);

                return [
                    'encrypted' => $encrypted,
                    'decrypted_back' => $decrypted,
                    'round_trip_ok' => $decrypted === $value,
                    'hash' => hashData($value),
                ];
        }
    }

    /** @param array<string, mixed>|null $result */
    private function page(string $action, string $value, ?array $result): string
    {
        $options = '';
        foreach (self::ACTIONS as $a) {
            $options .= '<option value="' . $a . '"' . ($a === $action ? ' selected' : '') . '>' . $a . '</option>';
        }

        $rows = '';
        foreach ($result ?? [] as $key => $out) {
            $text = is_bool($out) ? ($out ? 'true' : 'false') : (string) $out;
            $rows .= '<tr><th>' . e($key) . '</th><td><code>' . e($text) . '</code></td></tr>';
        }
        $table = $result === null ? '<p>Enter a value and press Run.</p>' : '<table>' . $rows . '</table>';

        return <<<HTML
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>DPDP encryption test (local only)</title>
<style>
  body { font-family: system-ui, sans-serif; max-width: 900px; margin: 2rem auto; padding: 0 1rem; color: #222; }
  form { display: flex; gap: .5rem; margin: 1rem 0; }
  input[type=text] { flex: 1; padding: .5rem; font-family: monospace; }
  select, button { padding: .5rem; }
  table { border-collapse: collapse; width: 100%; }
  th, td { border: 1px solid #ccc; padding: .5rem; text-align: left; vertical-align: top; }
  th { width: 160px; background: #f5f5f5; }
  code { word-break: break-all; }
  .note { color: #a33; }
</style>
</head>
<body>
<h1>DPDP encryption test</h1>
<p class="note">Local only (APP_ENV=local). Uses encryptData(), decryptData() and hashData() with this server's APP_KEY.</p>
<form method="get">
  <select name="action">{$options}</select>
  <input type="text" name="value" value="{$this->attr($value)}" placeholder="Value to encrypt, or an encrypted string (eyJpdiI6...) to decrypt" autofocus>
  <button type="submit">Run</button>
</form>
{$table}
<p>URL examples: <code>?action=encrypt&amp;value=9876543210</code>, <code>?action=decrypt&amp;value=eyJpdiI6...</code>, <code>?action=hash&amp;value=ro@gmail.com</code>, add <code>&amp;format=json</code> for JSON.</p>
</body>
</html>
HTML;
    }

    private function attr(string $value): string
    {
        return e($value);
    }
}
