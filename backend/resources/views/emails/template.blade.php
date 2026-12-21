{{-- Email from Administration -> Email & SMS Templates ($bodyHtml is sanitised and escaped by MessageTemplateService::toHtml). --}}
@extends('emails.layout')

@section('title', $mailSubject)
@section('preheader', \Illuminate\Support\Str::limit(preg_replace('/\s+/', ' ', $bodyText), 120))
{{-- The template text carries its own "Regards, ..." lines. --}}
@section('no_signature', '1')

@section('content')
    {!! $bodyHtml !!}
@endsection
