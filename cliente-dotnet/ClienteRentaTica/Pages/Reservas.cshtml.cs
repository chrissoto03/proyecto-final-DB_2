using Microsoft.AspNetCore.Mvc;

namespace ClienteRentaTica.Pages;

public sealed class ReservasModel(IHttpClientFactory httpClientFactory) : ClientApiPageModel(httpClientFactory)
{
    private static readonly HashSet<string> Estados = new(StringComparer.OrdinalIgnoreCase) { "Pendiente", "Confirmada", "En curso", "Completada", "Cancelada" };
    [BindProperty(SupportsGet = true)] public string? Estado { get; set; }
    public List<IndexModel.ReservationSummary> Reservas { get; private set; } = [];
    public async Task OnGetAsync()
    {
        if (!IsAuthenticated) return;
        if (!string.IsNullOrWhiteSpace(Estado) && !Estados.Contains(Estado)) { ErrorMessage = "El estado de reserva solicitado no es válido."; return; }
        var path = string.IsNullOrWhiteSpace(Estado) ? "api/reservas" : "api/reservas?estado=" + Uri.EscapeDataString(Estado);
        Reservas = await LoadListAsync<IndexModel.ReservationSummary>(path);
    }
}
