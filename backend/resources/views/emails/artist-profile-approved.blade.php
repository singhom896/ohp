@extends('emails.layout')

@section('title', $initial ? 'Your '.config('portal.name').' Profile Has Been Verified' : 'Your '.config('portal.name').' Profile Update Has Been Verified')
@section('preheader', $initial ? 'Your artist profile has been verified.' : 'Your artist profile update has been verified.')
@section('heading', $initial ? 'Profile Verified' : 'Profile Update Verified')

@section('status')
    @include('emails.partials.status', ['label' => 'Verified', 'tone' => 'success'])
@endsection

@section('content')
    <p style="margin:0 0 12px;">Dear {{ $artistName }},</p>

    @if ($initial)
        <p style="margin:0;">Your artist profile has been reviewed and verified. It is now live on {{ config('portal.name') }}.</p>
    @else
        <p style="margin:0;">Your artist profile update has been verified and is now live.</p>
    @endif

    @include('emails.partials.details', ['rows' => [
        'Reference' => $registrationId,
        'Verified on' => \App\Support\MailDate::format($decidedAt ?? null),
    ]])

    @if (filled($remarks ?? null))
        @include('emails.partials.notice', ['tone' => 'info', 'title' => 'Remarks', 'body' => $remarks])
    @endif

    @include('emails.partials.button', ['url' => $loginUrl, 'label' => 'Log In'])
@endsection
