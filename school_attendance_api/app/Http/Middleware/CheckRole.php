<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class CheckRole
{
    /**
     * Handle an incoming request.
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     * @param  string  ...$roles
     */
    public function handle(Request $request, Closure $next, string ...$roles): Response
    {
        $user = $request->user();

        // 1. Vérifier si l'utilisateur est authentifié
        if (! $user) {
            return response()->json([
                'success' => false,
                'message' => 'Non authentifié. Jeton d\'accès manquant ou invalide.',
            ], 401);
        }

        // 2. Vérifier si le compte est actif
        if (! $user->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Votre compte est suspendu ou inactif. Veuillez contacter la direction.',
            ], 403);
        }

        // 3. Vérifier la correspondance de rôle
        if (! empty($roles) && ! in_array($user->role, $roles, true)) {
            return response()->json([
                'success' => false,
                'message' => sprintf(
                    'Accès interdit. Votre rôle (%s) n\'est pas autorisé à accéder à cette ressource.',
                    $user->role
                ),
            ], 403);
        }

        return $next($request);
    }
}
