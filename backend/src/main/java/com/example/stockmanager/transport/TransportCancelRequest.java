package com.example.stockmanager.transport;

import jakarta.validation.constraints.NotBlank;

public record TransportCancelRequest(@NotBlank String reason) {
}
