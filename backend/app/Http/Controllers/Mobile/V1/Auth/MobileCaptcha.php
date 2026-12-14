<?php

namespace App\Http\Controllers\Mobile\V1\Auth;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Str;

/**
 * CAPTCHA for the mobile app (sign-in, sign-up, forgot password).
 *
 * Independent of the web CAPTCHA: its own image, its own cache namespace
 * ("mobile:captcha:"), so a web key cannot be used in the app or the reverse.
 *
 *  - 5 characters, capitals and digits without look-alikes (no I L O 0 1)
 *  - each key is single use and valid for EXPIRE seconds
 *  - only an HMAC of the answer is cached, checked case-insensitively
 */
final class MobileCaptcha
{
    private const CHARS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    private const LENGTH = 5;
    public const EXPIRE = 300;
    private const WIDTH = 260;
    private const HEIGHT = 72;
    private const FONT_SIZE = 32;
    private const FONT = 'vendor/mews/captcha/assets/fonts/Asap_700.ttf';

    /** @return array{key: string, img: string, expires_in: int} */
    public static function issue(): array
    {
        $text = '';
        for ($i = 0; $i < self::LENGTH; $i++) {
            $text .= self::CHARS[random_int(0, strlen(self::CHARS) - 1)];
        }
        $key = Str::random(40);
        Cache::put(self::cacheKey($key), self::digest($text), self::EXPIRE);

        return [
            'key' => $key,
            'img' => 'data:image/png;base64,'.base64_encode(self::render($text)),
            'expires_in' => self::EXPIRE,
        ];
    }

    /** True once for the right answer; the key is spent either way. */
    public static function check(string $value, string $key): bool
    {
        $expected = Cache::pull(self::cacheKey($key));

        return is_string($expected) && hash_equals($expected, self::digest($value));
    }

    public static function rules(): array
    {
        return [
            'captcha_key' => ['required', 'string', 'max:255'],
            'captcha' => [
                'required', 'string', 'max:20',
                function (string $attribute, mixed $value, \Closure $fail) {
                    $key = (string) request()->input('captcha_key', '');
                    if ($key === '' || ! self::check((string) $value, $key)) {
                        $fail('The CAPTCHA code is incorrect or has expired. Please try again.');
                    }
                },
            ],
        ];
    }

    public static function messages(): array
    {
        return [
            'captcha.required' => 'Please enter the CAPTCHA code.',
            'captcha_key.required' => 'Please reload the CAPTCHA and try again.',
        ];
    }

    private static function digest(string $text): string
    {
        return hash_hmac('sha256', strtoupper((string) preg_replace('/\s+/', '', $text)), 'mobile-captcha|'.config('app.key'));
    }

    private static function cacheKey(string $key): string
    {
        return 'mobile:captcha:'.hash('sha256', $key);
    }

    /** PNG bytes: noise behind the text, common baseline, small tilt per character. */
    private static function render(string $text): string
    {
        $w = self::WIDTH;
        $h = self::HEIGHT;
        $font = base_path(self::FONT);

        $img = imagecreatetruecolor($w, $h);
        imageantialias($img, true);
        imagefilledrectangle($img, 0, 0, $w, $h, imagecolorallocate($img, 0xFD, 0xF8, 0xF1));

        $noise = [
            imagecolorallocate($img, 0xE6, 0xD9, 0xC8),
            imagecolorallocate($img, 0xDD, 0xE3, 0xEE),
            imagecolorallocate($img, 0xEC, 0xD5, 0xDC),
        ];
        for ($i = 0; $i < 160; $i++) {
            imagefilledellipse($img, random_int(0, $w), random_int(0, $h), 2, 2, $noise[$i % 3]);
        }
        imagesetthickness($img, 2);
        for ($i = 0; $i < 2; $i++) {
            $y0 = random_int(10, $h - 10);
            $amp = random_int(6, 14);
            $phase = random_int(0, 314) / 100;
            [$px, $py] = [0, $y0];
            for ($x = 4; $x <= $w; $x += 4) {
                $y = (int) ($y0 + $amp * sin($x / 28 + $phase));
                imageline($img, $px, $py, $x, $y, $noise[$i]);
                [$px, $py] = [$x, $y];
            }
        }

        $ink = [
            imagecolorallocate($img, 0x1B, 0x1F, 0x4A),
            imagecolorallocate($img, 0x6E, 0x01, 0x00),
            imagecolorallocate($img, 0x01, 0x34, 0x7C),
            imagecolorallocate($img, 0x0B, 0x5A, 0x29),
        ];
        $advances = [];
        foreach (str_split($text) as $ch) {
            $box = imagettfbbox(self::FONT_SIZE, 0, $font, $ch);
            $advances[] = abs($box[2] - $box[0]) + 10;
        }
        $x = (int) (($w - array_sum($advances) + 10) / 2);
        $baseline = (int) ($h / 2 + self::FONT_SIZE / 2) + 2;
        foreach (str_split($text) as $i => $ch) {
            imagettftext($img, self::FONT_SIZE, random_int(-14, 14), $x, $baseline + random_int(-3, 3), $ink[random_int(0, 3)], $font, $ch);
            $x += $advances[$i];
        }

        imagesetthickness($img, 1);
        imageline($img, random_int(10, 40), random_int(20, $h - 20), random_int($w - 40, $w - 10), random_int(20, $h - 20),
            imagecolorallocate($img, 0xD9, 0xB3, 0xBE));

        ob_start();
        imagepng($img);
        $png = (string) ob_get_clean();
        imagedestroy($img);

        return $png;
    }
}
