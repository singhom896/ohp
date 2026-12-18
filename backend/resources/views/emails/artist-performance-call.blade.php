@extends('emails.layout')

@php($heading = ['rescheduled' => 'Performance Rescheduled', 'cancelled' => 'Performance Cancelled'][$event] ?? 'Invitation for Performance')

@section('title', $heading.' – '.config('portal.name'))
@section('preheader', $heading.': '.$scheduledAt)
@section('heading', $heading)

@section('status')
    @include('emails.partials.status', ['label' => $mode === 'online' ? 'Online' : 'Physical', 'tone' => $event === 'cancelled' ? 'danger' : 'info'])
@endsection

@section('content')
    <p style="margin:0 0 12px;">Dear {{ $artistName }},</p>

    @if ($event === 'cancelled')
        <p style="margin:0;">Your performance for the review of your registration has been cancelled.</p>
    @elseif ($event === 'rescheduled')
        <p style="margin:0;">Your performance for the review of your registration has been rescheduled. Please note the new details.</p>
    @else
        <p style="margin:0;">You are invited to perform as part of the review of your registration. Your registration will be decided after the performance.</p>
    @endif

    @include('emails.partials.details', ['rows' => [
        'Reference' => $registrationId,
        'Mode' => $mode === 'online' ? 'Online' : 'Physical (in person)',
        'Date and time' => $scheduledAt,
        'Venue' => $venue,
        'Meeting link' => $event === 'cancelled' ? null : $meetingLink,
    ]])

    @if ($event === 'cancelled' && $reason)
        @include('emails.partials.notice', ['tone' => 'danger', 'title' => 'Reason', 'body' => $reason])
    @elseif ($event !== 'cancelled' && $instructions)
        @include('emails.partials.notice', ['tone' => 'info', 'title' => 'Instructions', 'body' => $instructions])
    @endif

    @if ($event !== 'cancelled' && $meetingLink)
        @include('emails.partials.button', ['url' => $meetingLink, 'label' => 'Join Online'])
    @else
        @include('emails.partials.button', ['url' => $loginUrl, 'label' => 'Log In'])
    @endif
@endsection
