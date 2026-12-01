<?php

namespace Tests\Feature;

use App\Models\User;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    /**
     * 1. Test validation des champs obligatoires
     */
    public function test_login_requires_email_and_password(): void
    {
        $response = $this->postJson('/api/auth/login', []);

        $response->assertStatus(422)
            ->assertJson([
                'success' => false,
            ])
            ->assertJsonValidationErrors(['email', 'password']);
    }

    /**
     * 2. Test identifiants incorrects (401)
     */
    public function test_login_fails_with_invalid_credentials(): void
    {
        $response = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'mauvais_mot_de_passe',
        ]);

        $response->assertStatus(401)
            ->assertJson([
                'success' => false,
                'message' => 'Identifiants incorrects. Veuillez vérifier votre email et mot de passe.',
            ]);
    }

    /**
     * 3. Test connexion Étudiant réussie avec profil associé
     */
    public function test_student_can_login_and_receive_token_and_profile(): void
    {
        $response = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);

        $response->assertStatus(200)
            ->assertJsonStructure([
                'success',
                'message',
                'data' => [
                    'token',
                    'token_type',
                    'user' => [
                        'id',
                        'name',
                        'email',
                        'role',
                        'profile' => [
                            'type',
                            'student_id',
                            'student_number',
                            'birth_date',
                        ],
                    ],
                ],
            ])
            ->assertJson([
                'success' => true,
                'data' => [
                    'token_type' => 'Bearer',
                    'user' => [
                        'email' => 'yasmine@schoolattendance.test',
                        'role' => 'etudiant',
                        'profile' => [
                            'type' => 'student',
                            'student_number' => 'ETU2024001',
                        ],
                    ],
                ],
            ]);
    }

    /**
     * 4. Test consultation du profil /api/auth/me
     */
    public function test_authenticated_user_can_access_profile_me(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);

        $token = $loginResponse->json('data.token');

        $response = $this->withToken($token)->getJson('/api/auth/me');

        $response->assertStatus(200)
            ->assertJson([
                'success' => true,
                'data' => [
                    'email' => 'yasmine@schoolattendance.test',
                    'role' => 'etudiant',
                ],
            ]);
    }

    /**
     * 5. Test contrôle d'accès : Étudiant autorisé sur son espace, interdit ailleurs
     */
    public function test_student_role_authorization_and_forbidden_access(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        // Accès étudiant autorisé (200)
        $this->withToken($token)
            ->getJson('/api/test/student')
            ->assertStatus(200)
            ->assertJson(['success' => true]);

        // Accès enseignant interdit (403)
        $this->withToken($token)
            ->getJson('/api/test/teacher')
            ->assertStatus(403)
            ->assertJson(['success' => false]);

        // Accès directeur interdit (403)
        $this->withToken($token)
            ->getJson('/api/test/director')
            ->assertStatus(403)
            ->assertJson(['success' => false]);
    }

    /**
     * 6. Test contrôle d'accès : Enseignant autorisé sur son espace, interdit sur étudiant et directeur
     */
    public function test_teacher_role_authorization_and_forbidden_access(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'prof.martin@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        // Accès enseignant autorisé (200)
        $this->withToken($token)
            ->getJson('/api/test/teacher')
            ->assertStatus(200)
            ->assertJson(['success' => true]);

        // Accès étudiant interdit (403)
        $this->withToken($token)
            ->getJson('/api/test/student')
            ->assertStatus(403);

        // Accès directeur interdit (403)
        $this->withToken($token)
            ->getJson('/api/test/director')
            ->assertStatus(403);
    }

    /**
     * 7. Test contrôle d'accès : Directeur autorisé sur son espace
     */
    public function test_director_role_authorization(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'directeur@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        // Accès directeur autorisé (200)
        $this->withToken($token)
            ->getJson('/api/test/director')
            ->assertStatus(200)
            ->assertJson(['success' => true]);
    }

    /**
     * 8. Test déconnexion et révocation du jeton (401 après logout)
     */
    public function test_logout_revokes_token_and_blocks_further_requests(): void
    {
        $loginResponse = $this->postJson('/api/auth/login', [
            'email' => 'yasmine@schoolattendance.test',
            'password' => 'password',
        ]);
        $token = $loginResponse->json('data.token');

        // Déconnexion
        $logoutResponse = $this->withToken($token)->postJson('/api/auth/logout');
        $logoutResponse->assertStatus(200)
            ->assertJson(['success' => true]);

        // Réinitialiser la mémoire du guard pour simuler une nouvelle requête HTTP
        $this->app['auth']->forgetGuards();

        // Tentative d'accès après logout avec le même token -> doit échouer (401)
        $this->withToken($token)
            ->getJson('/api/auth/me')
            ->assertStatus(401);
    }
}
