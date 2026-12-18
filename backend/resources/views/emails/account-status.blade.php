@extends('emails.layout')

@php($blocked = in_array($change, ['suspended', 'revoked'], true))
@php($untilText = $until ? \Illuminate\Support\Carbon::parse($until)->format('d M Y') : null)

@section('title', 'Account '.ucfirst($change).' – '.config('portal.name'))
@section('preheader', $blocked ? 'Your account can no longer be used to sign in.' : 'You can sign in to your account again.')
@section('heading', 'Account '.ucfirst($change))

@section('status')
    @include('emails.partials.status', ['label' => ucfirst($change), 'tone' => $blocked ? 'danger' : 'success'])
@endsection

@section('content')
    <p style="margin:0 0 12px;">Dear {{ $name }},</p>

    @if ($change === 'suspended')
        <p style="margin:0;">Your {{ config('portal.name') }} account has been suspended{{ $untilText ? ' until '.$untilText : '' }}. While it is suspended you cannot sign in, and your profile is not shown publicly or offered for opportunities.</p>
    @elseif ($change === 'revoked')
        <p style="margin:0;">Your {{ config('portal.name') }} account has been revoked. You can no longer sign in, and your profile is no longer shown publicly or offered for opportunities.</p>
    @else
        <p style="margin:0;">Your {{ config('portal.name') }} account has been {{ $change }}. You can sign in and use it again.</p>
    @endif

    @if ($reason)
        @include('emails.partials.notice', ['tone' => $blocked ? 'danger' : 'info', 'title' => $blocked ? 'Reason' : 'Note', 'body' => $reason])
    @endif

    @include('emails.partials.details', ['rows' => array_filter([
        'Reference' => $registrationId,
        'Suspended until' => $change === 'suspended' ? $untilText : null,
        'Date' => \App\Support\MailDate::format(now()),
    ])])

    @if ($blocked)
        <p style="margin:0;">If you think this is a mistake, please contact the Zonal Cultural Centre or the portal administrator.</p>
    @else
        @include('emails.partials.button', ['url' => $loginUrl, 'label' => 'Log In'])
    @endif
@endsection
