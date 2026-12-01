<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Resources\UserResource;
use App\Models\AuditLog;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    /**
     * Authentification et génération du jeton Sanctum (Bearer Token).
     *
     * @param  LoginRequest  $request
     * @return JsonResponse
     */
    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::where('email', $request->email)->first();

        // 1. Vérifier la correspondance des identifiants
        if (! $user || ! Hash::check($request->password, $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Identifiants incorrects. Veuillez vérifier votre email et mot de passe.',
            ], 401);
        }

        // 2. Vérifier si le compte est actif
        if (! $user->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Votre compte a été désactivé par l\'administration.',
            ], 403);
        }

        // 3. Charger le profil associé selon le rôle
        $user->load(['student', 'teacher']);

        // 4. Générer le jeton personnel d'API
        $deviceName = $request->header('User-Agent', 'SchoolAttendance Mobile');
        $token = $user->createToken($deviceName)->plainTextToken;

        // 5. Enregistrer l'action dans le journal d'audit
        AuditLog::create([
            'user_id' => $user->id,
            'action' => 'AUTH_LOGIN',
            'entity_type' => 'User',
            'entity_id' => $user->id,
            'old_values' => null,
            'new_values' => [
                'email' => $user->email,
                'role' => $user->role,
            ],
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Connexion réussie.',
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => new UserResource($user),
            ],
        ], 200);
    }

    /**
     * Déconnexion sécurisée et révocation du jeton actif.
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function logout(Request $request): JsonResponse
    {
        $user = $request->user();

        // Révoquer le jeton utilisé pour cette requête
        $request->user()->currentAccessToken()->delete();

        // Journaliser la déconnexion
        AuditLog::create([
            'user_id' => $user->id,
            'action' => 'AUTH_LOGOUT',
            'entity_type' => 'User',
            'entity_id' => $user->id,
            'old_values' => null,
            'new_values' => null,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Déconnexion réussie. Le jeton a été révoqué avec succès.',
        ], 200);
    }

    /**
     * Consultation des informations du profil connecté.
     *
     * @param  Request  $request
     * @return JsonResponse
     */
    public function me(Request $request): JsonResponse
    {
        $user = $request->user()->load(['student', 'teacher']);

        return response()->json([
            'success' => true,
            'message' => 'Profil utilisateur récupéré avec succès.',
            'data' => new UserResource($user),
        ], 200);
    }
}
