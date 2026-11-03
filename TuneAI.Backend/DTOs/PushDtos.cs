namespace TuneAI.Backend.DTOs;

public record RegisterPushDeviceDto(
    string DeviceToken,
    string? Platform = null
);
