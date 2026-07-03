package com.example.stockmanager.auth;

import com.example.stockmanager.user.UserResponse;

public record AuthResponse(
        String accessToken,
        String tokenType,
        long expiresIn,
        UserResponse user
) {
}
