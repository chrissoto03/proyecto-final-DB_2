using System.Text.Json;
using Microsoft.AspNetCore.Mvc;

namespace ClienteRentaTica.Pages;

public sealed class InventarioModel(IHttpClientFactory httpClientFactory) : ClientApiPageModel(httpClientFactory)
{
    public static readonly IReadOnlyList<(string Valor, string Etiqueta)> Pestanas =
    [
        ("Todo", "Todo el inventario"), ("Disponible", "Disponible"), ("Reservado", "Reservado"),
        ("Alquilado", "Alquilado"), ("Mantenimiento", "En mantenimiento"), ("Averiado", "Averiado"),
        ("Fuera de servicio", "Fuera de servicio")
    ];
    [BindProperty(SupportsGet = true)] public string Estado { get; set; } = "Todo";
    public List<JsonElement> Equipos { get; private set; } = [];
    public string Titulo => Pestanas.First(tab => tab.Valor.Equals(Estado, StringComparison.OrdinalIgnoreCase)).Etiqueta;
    public bool EsTodo => Estado.Equals("Todo", StringComparison.OrdinalIgnoreCase);

    public async Task OnGetAsync()
    {
        if (!Pestanas.Any(tab => tab.Valor.Equals(Estado, StringComparison.OrdinalIgnoreCase)))
        {
            ErrorMessage = "El filtro de inventario solicitado no es válido.";
            Estado = "Todo";
        }
        if (!IsAuthenticated) return;
        Equipos = await LoadStateAsync(Estado);
        if (EsTodo) Equipos = Equipos.OrderBy(e => Text(e, "codigo_interno"), StringComparer.OrdinalIgnoreCase).ToList();
    }

    private async Task<List<JsonElement>> LoadStateAsync(string estado)
    {
        var body = await SendProtectedAsync(HttpMethod.Get, "api/equipos?estado=" + Uri.EscapeDataString(estado));
        if (body is null) return [];
        try
        {
            using var document = JsonDocument.Parse(body);
            return document.RootElement.GetProperty("datos").EnumerateArray().Select(row => row.Clone()).ToList();
        }
        catch (JsonException)
        {
            ErrorMessage = "No se pudo leer la consulta de inventario.";
            return [];
        }
    }

    public static string Text(JsonElement row, string property) => row.TryGetProperty(property, out var value) ? value.ToString() : "—";
}
