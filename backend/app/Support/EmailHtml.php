<?php

namespace App\Support;

/**
 * HTML of the email templates (Administration -> Email & SMS Templates, edited
 * with CKEditor): sanitising, plain text -> HTML for old texts, HTML -> text
 * for the plain-text part of the email.
 */
final class EmailHtml
{
    private static ?\HTMLPurifier $purifier = null;

    /** Keep only formatting that email clients show; no scripts, images, forms or iframes. */
    public static function clean(string $html): string
    {
        if (! class_exists(\HTMLPurifier::class)) {
            return strip_tags($html, '<p><br><strong><b><em><i><u><s><a><ul><ol><li><h2><h3><h4><h5><blockquote><hr><span><table><thead><tbody><tr><th><td>');
        }
        if (! self::$purifier) {
            $config = \HTMLPurifier_Config::createDefault();
            $config->set('Cache.DefinitionImpl', null);
            $config->set('HTML.Allowed', 'p[style],br,strong,b,em,i,u,s,a[href|target|rel],ul,ol,li,h2[style],h3[style],h4[style],h5[style],blockquote,hr,span[style],table,thead,tbody,tr,th[colspan|rowspan],td[colspan|rowspan]');
            $config->set('CSS.AllowedProperties', ['color', 'background-color', 'text-align', 'font-size', 'font-family', 'font-weight', 'font-style', 'text-decoration']);
            $config->set('Attr.AllowedFrameTargets', ['_blank']);
            $config->set('URI.AllowedSchemes', ['http' => true, 'https' => true, 'mailto' => true, 'tel' => true]);
            $config->set('AutoFormat.RemoveEmpty', false);
            self::$purifier = new \HTMLPurifier($config);
        }

        return trim(self::$purifier->purify($html));
    }

    public static function isHtml(string $text): bool
    {
        return (bool) preg_match('#<(p|br|div|ul|ol|h[1-6]|table|strong|em|a)\b#i', $text);
    }

    /** Plain text (blank line = new paragraph, newline = line break) to HTML. */
    public static function fromText(string $text): string
    {
        $paragraphs = preg_split('/\n\s*\n/', trim(str_replace("\r\n", "\n", $text))) ?: [];

        return implode('', array_map(fn ($p) => '<p>' . nl2br(e($p), false) . '</p>', array_filter($paragraphs, fn ($p) => trim($p) !== '')));
    }

    /** HTML to readable plain text (paragraphs and line breaks kept). */
    public static function toText(string $html): string
    {
        $html = preg_replace('#<br\s*/?>\s*#i', "\n", $html);
        $html = preg_replace('#</(p|h[1-6]|blockquote|tr|table|ul|ol)>#i', "\n\n", $html);
        $html = preg_replace('#</li>#i', "\n", $html);
        $html = preg_replace('#<li[^>]*>#i', '- ', $html);
        $html = preg_replace('#<a\s[^>]*href="([^"]+)"[^>]*>(.*?)</a>#is', '$2 ($1)', $html);
        $text = html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8');
        $text = preg_replace("/[ \t]+\n/", "\n", $text);

        return trim(preg_replace("/\n{3,}/", "\n\n", $text));
    }

    /** True when the HTML has no visible text. */
    public static function isEmpty(string $html): bool
    {
        return trim(str_replace("\u{00A0}", ' ', html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8'))) === '';
    }
}
