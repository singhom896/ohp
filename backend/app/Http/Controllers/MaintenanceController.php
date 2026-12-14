<?php

namespace App\Http\Controllers;

use Illuminate\Http\Response;
use Illuminate\Support\Facades\Artisan;
use App\Models\User;

/**
 * GET /clearit - clears the route, view and application caches, rebuilds the
 * config cache and makes sure the storage link exists (for servers without
 * shell access). The website itself is the Next.js app in /frontend.
 */
class MaintenanceController extends Controller
{
    public function clearit(): Response
    {
        Artisan::call('route:clear');
        Artisan::call('view:clear');
        Artisan::call('cache:clear');
        Artisan::call('config:cache');
        Artisan::call('storage:link');

        return response("All commands executed successfully. Cache cleared successfully.\n", 200, ['Content-Type' => 'text/plain; charset=UTF-8']);
    }

     public function checkfun()
    {
        // Retrieve all records from the users table
        $users = User::all();

        // Return as JSON (for APIs/AJAX)
        return response()->json($users);

        // OR pass to a Blade view:
        // return view('your-view-name', compact('users'));
    }
}
