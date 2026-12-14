using System.Text.Json;
using Microsoft.AspNetCore.Mvc;

namespace ClienteRentaTica.Pages;

public sealed class ClientesModel(IHttpClientFactory factory) : ClientApiPageModel(factory)
{
    public sealed record Cliente(int usuario_id, string nombre_completo, string email,
        string? telefono, string? documento_identidad, bool editable);

    public List<Cliente> Clientes { get; private set; } = [];
    public Cliente? Seleccionado { get; private set; }
    [BindProperty] public string Nombre { get; set; } = "";
    [BindProperty] public string Correo { get; set; } = "";
    [BindProperty] public string? Telefono { get; set; }
    [BindProperty] public string? Documento { get; set; }
    [BindProperty] public string? Clave { get; set; }

    private async Task CargarAsync(int? id)
    {
        Clientes = await LoadListAsync<Cliente>("api/clientes");
        if (!id.HasValue) return;
        var body = await SendProtectedAsync(HttpMethod.Get, $"api/clientes/{id}");
        if (body is not null) Seleccionado = JsonSerializer.Deserialize<Cliente>(body);
    }

    public async Task OnGetAsync(int? id)
    {
        await CargarAsync(id);
        if (Seleccionado is null) return;
        Nombre = Seleccionado.nombre_completo;
        Correo = Seleccionado.email;
        Telefono = Seleccionado.telefono;
        Documento = Seleccionado.documento_identidad;
    }

    public async Task<IActionResult> OnPostAsync(int? id)
    {
        var datos = new Dictionary<string, string?> {
            ["nombre_completo"] = Nombre, ["email"] = Correo, ["telefono"] = Telefono,
            ["documento_identidad"] = Documento
        };
        if (!id.HasValue) datos["password"] = Clave;
        var result = id.HasValue
            ? await SendProtectedAsync(HttpMethod.Put, $"api/clientes/{id}", datos)
            : await SendProtectedAsync(HttpMethod.Post, "api/clientes", datos);
        if (result is not null) return RedirectToPage(new { id = id ?? JsonSerializer.Deserialize<JsonElement>(result).GetProperty("usuario_id").GetInt32() });
        await CargarAsync(id);
        return Page();
    }

    public async Task<IActionResult> OnPostEliminarAsync(int id)
    {
        if (await SendProtectedAsync(HttpMethod.Delete, $"api/clientes/{id}") is not null)
            return RedirectToPage("/Clientes", new { id = (int?)null });
        await OnGetAsync(id);
        return Page();
    }
}
