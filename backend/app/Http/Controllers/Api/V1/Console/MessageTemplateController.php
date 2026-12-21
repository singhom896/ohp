<?php

namespace App\Http\Controllers\Api\V1\Console;

use App\Http\Controllers\Api\Concerns\ApiResponse;
use App\Http\Controllers\Controller;
use App\Models\MessageTemplate;
use App\Services\EmailService;
use App\Services\MessageTemplateService;
use App\Services\SmsService;
use App\Support\EmailHtml;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

/**
 * Administration -> Email & SMS Templates (module /message-templates, Super Admin).
 * Templates are fixed by code (no create / delete): the Super Admin edits the
 * text, switches a template on or off, restores the default, previews it and
 * sends a test.
 */
class MessageTemplateController extends Controller
{
    use ApiResponse;

    public function __construct(private readonly MessageTemplateService $templates) {}

    public function index(Request $request): JsonResponse
    {
        $f = $request->validate([
            'channel' => ['nullable', Rule::in(MessageTemplate::CHANNELS)],
            'module' => ['nullable', 'string', 'max:100'],
            'status' => ['nullable', Rule::in(['active', 'inactive', 'connected', 'not_connected'])],
            'search' => ['nullable', 'string', 'max:100'],
        ]);

        $rows = MessageTemplate::query()
            ->when($f['channel'] ?? null, fn ($q, $c) => $q->where('channel', $c))
            ->when($f['module'] ?? null, fn ($q, $m) => $q->where('module_name', $m))
            ->when(($f['status'] ?? null) === 'active', fn ($q) => $q->where('active', true))
            ->when(($f['status'] ?? null) === 'inactive', fn ($q) => $q->where('active', false))
            ->when($f['search'] ?? null, function ($q, $s) {
                $like = '%' . str_replace(['\\', '%', '_'], ['\\\\', '\\%', '\\_'], $s) . '%';
                $q->where(fn ($w) => $w->where('title', 'ilike', $like)->orWhere('subject', 'ilike', $like)
                    ->orWhere('body', 'ilike', $like)->orWhere('code', 'ilike', $like));
            })
            ->orderByRaw("CASE channel WHEN 'email' THEN 0 ELSE 1 END")->orderBy('sr_no')
            ->get()
            ->map(fn (MessageTemplate $t) => $this->row($t));

        if (in_array($f['status'] ?? null, ['connected', 'not_connected'], true)) {
            $want = $f['status'] === 'connected';
            $rows = $rows->filter(fn ($r) => $r['connected'] === $want)->values();
        }

        return $this->success([
            'items' => $rows,
            'modules' => MessageTemplate::query()->when($f['channel'] ?? null, fn ($q, $c) => $q->where('channel', $c))
                ->distinct()->orderBy('module_name')->pluck('module_name'),
            'counts' => [
                'email' => MessageTemplate::query()->where('channel', 'email')->count(),
                'sms' => MessageTemplate::query()->where('channel', 'sms')->count(),
                'inactive' => MessageTemplate::query()->where('active', false)->count(),
            ],
            'delivery' => ['email' => EmailService::enabled(), 'sms' => SmsService::enabled(), 'sms_driver' => (string) config('otp.sms.driver', 'log')],
        ]);
    }

    public function show(int $id): JsonResponse
    {
        $t = MessageTemplate::query()->findOrFail($id);

        return $this->success($this->row($t, true) + ['samples' => MessageTemplateService::sampleValues()]);
    }

    public function update(Request $request, int $id): JsonResponse
    {
        $t = MessageTemplate::query()->findOrFail($id);
        $data = $request->validate([
            'subject' => [$t->channel === 'email' ? 'required' : 'nullable', 'string', 'max:255'],
            'body' => ['required', 'string', 'max:' . ($t->channel === 'sms' ? 1000 : 30000)],
            'dlt_template_id' => ['nullable', 'string', 'max:50', 'regex:/^[A-Za-z0-9_-]*$/'],
            'active' => ['nullable', 'boolean'],
        ], [
            'subject.required' => 'Please enter the email subject.',
            'body.required' => 'Please enter the message.',
            'dlt_template_id.regex' => 'The DLT template ID may only contain letters, digits, "-" and "_".',
        ]);

        // Email text comes from CKEditor: keep only safe formatting.
        if ($t->channel === 'email') {
            $data['body'] = EmailHtml::clean($data['body']);
            if (EmailHtml::isEmpty($data['body'])) {
                return $this->error('Please enter the email text.', 422, 'validation_error', ['body' => ['Please enter the email text.']]);
            }
        }

        // Only the placeholders this message can fill are allowed.
        $allowed = $t->placeholders ?? [];
        $used = MessageTemplateService::placeholdersIn(($data['subject'] ?? '') . ' ' . $data['body']);
        $unknown = array_values(array_diff($used, $allowed));
        if ($unknown) {
            return $this->error('This template cannot fill: [' . implode('], [', $unknown) . ']. Use only the placeholders listed.', 422, 'validation_error', [
                'body' => ['Unknown placeholder: [' . implode('], [', $unknown) . ']. Allowed: ' . ($allowed ? '[' . implode('], [', $allowed) . ']' : 'none') . '.'],
            ]);
        }

        $t->fill([
            'subject' => $t->channel === 'email' ? trim($data['subject']) : null,
            'body' => rtrim(str_replace("\r\n", "\n", $data['body'])),
            'dlt_template_id' => $t->channel === 'sms' ? (trim((string) ($data['dlt_template_id'] ?? '')) ?: null) : null,
            'active' => $t->locked ? true : (bool) ($data['active'] ?? $t->active),
            'updated_by' => $request->user()?->id,
        ])->save();

        return $this->success($this->row($t->fresh(), true), 'The template has been updated.');
    }

    public function status(Request $request, int $id): JsonResponse
    {
        $t = MessageTemplate::query()->findOrFail($id);
        if ($t->locked) {
            return $this->error('This OTP template is needed for sign-up and login and cannot be switched off.', 422, 'locked');
        }
        $t->forceFill(['active' => ! $t->active, 'updated_by' => $request->user()?->id])->save();

        return $this->success($this->row($t), $t->active ? 'The template has been switched on.' : 'The template has been switched off: this message will not be sent.');
    }

    public function reset(Request $request, int $id): JsonResponse
    {
        $t = MessageTemplate::query()->findOrFail($id);
        $t->forceFill(['subject' => $t->default_subject, 'body' => $t->default_body, 'updated_by' => $request->user()?->id])->save();

        return $this->success($this->row($t->fresh(), true), 'The default text has been restored.');
    }

    /** Render the (unsaved) text with sample values. */
    public function preview(Request $request, int $id): JsonResponse
    {
        $t = MessageTemplate::query()->findOrFail($id);
        $draft = $this->draft($t, $request);
        $values = MessageTemplateService::sampleValues();

        if ($t->channel === 'sms') {
            $text = $this->templates->renderSms($t->code, $values, $draft);

            return $this->success(['text' => $text, 'length' => mb_strlen((string) $text), 'parts' => self::smsParts((string) $text)]);
        }

        $mail = $this->templates->renderEmail($t->code, $values, $draft);
        $html = view('emails.template', ['bodyHtml' => $mail['html'], 'bodyText' => $mail['text'], 'mailSubject' => $mail['subject']])->render();

        return $this->success(['subject' => $mail['subject'], 'html' => $html]);
    }

    /** Send the (unsaved) text with sample values to an address / number. */
    public function test(Request $request, int $id): JsonResponse
    {
        $t = MessageTemplate::query()->findOrFail($id);
        $to = $request->validate([
            'to' => ['required', 'string', $t->channel === 'email' ? 'email:rfc' : 'regex:/^[6-9][0-9]{9}$/'],
        ], [
            'to.required' => $t->channel === 'email' ? 'Please enter an email address.' : 'Please enter a mobile number.',
            'to.regex' => 'Please enter a valid 10-digit mobile number.',
            'to.email' => 'Please enter a valid email address.',
        ])['to'];

        $draft = $this->draft($t, $request);
        $values = MessageTemplateService::sampleValues();
        if ($t->channel === 'email' && ! EmailService::enabled()) {
            return $this->error('Email is switched off on this server (EMAIL_ENABLED=false).', 422, 'email_disabled');
        }
        if ($t->channel === 'sms' && ! SmsService::enabled()) {
            return $this->error('SMS is switched off on this server (MOBILE_SMS_ENABLED=false).', 422, 'sms_disabled');
        }

        $sent = $t->channel === 'email'
            ? $this->templates->sendEmail($to, $t->code, $values, $draft)
            : $this->templates->sendSms($to, $t->code, $values, $draft);

        if (! $sent) {
            return $this->error('The test message could not be sent. Please check the mail / SMS settings and the log.', 502, 'send_failed');
        }
        $note = $t->channel === 'sms' && config('otp.sms.driver') === 'log' ? ' (SMS_DRIVER=log: written to the log, not sent to the phone)' : '';

        return $this->success(null, "Test message sent to {$to}{$note}.");
    }

    // ---------------------------------------------------------------------

    /** The template with the subject / body / DLT id from the form (not saved). */
    private function draft(MessageTemplate $t, Request $request): MessageTemplate
    {
        $d = clone $t;
        if ($request->filled('body')) {
            $d->body = (string) $request->input('body');
        }
        if ($t->channel === 'email' && $request->filled('subject')) {
            $d->subject = (string) $request->input('subject');
        }
        if ($t->channel === 'sms' && $request->has('dlt_template_id')) {
            $d->dlt_template_id = (string) $request->input('dlt_template_id') ?: null;
        }

        return $d;
    }

    private function row(MessageTemplate $t, bool $full = false): array
    {
        $row = [
            'id' => $t->id, 'channel' => $t->channel, 'code' => $t->code, 'sr_no' => $t->sr_no,
            'module' => $t->module_name, 'title' => $t->title, 'subject' => $t->subject, 'receiver' => $t->receiver,
            'active' => $t->active, 'locked' => $t->locked, 'proposed' => $t->proposed,
            'connected' => MessageTemplateService::isConnected($t->channel, $t->code),
            'customised' => $t->body !== $t->default_body || $t->subject !== $t->default_subject,
            'dlt_template_id' => $t->dlt_template_id, 'updated_at' => $t->updated_at?->toIso8601String(),
        ];
        if ($full) {
            $row += ['body' => $t->body, 'placeholders' => $t->placeholders ?? [], 'default_subject' => $t->default_subject, 'default_body' => $t->default_body];
        }

        return $row;
    }

    /** SMS parts: 160 characters (GSM) or 70 (Unicode) for one part. */
    private static function smsParts(string $text): int
    {
        $unicode = (bool) preg_match('/[^\x00-\x7F]/', $text);
        $len = mb_strlen($text);
        [$single, $multi] = $unicode ? [70, 67] : [160, 153];

        return $len <= $single ? 1 : (int) ceil($len / $multi);
    }
}
