using System.Text.Json;
using Microsoft.AspNetCore.Mvc;

namespace ClienteRentaTica.Pages;

public sealed class EditarEquipoModel(IHttpClientFactory factory) : ClientApiPageModel(factory)
{
    public sealed record Categoria(int categoria_id, string nombre);
    public List<Categoria> Categorias { get; private set; } = [];
    public int? Id { get; private set; }
    [BindProperty] public int CategoriaId { get; set; }
    [BindProperty] public string Codigo { get; set; } = "";
    [BindProperty] public string? Descripcion { get; set; }
    [BindProperty] public string? Notas { get; set; }
    [BindProperty] public string? Fecha { get; set; }

    public async Task OnGetAsync(int? id)
    {
        Id = id;
        Categorias = await LoadListAsync<Categoria>("api/categorias");
        if (!id.HasValue) return;
        var body = await SendProtectedAsync(HttpMethod.Get, $"api/equipos/{id}/ficha");
        if (body is null) return;
        var equipo = JsonSerializer.Deserialize<JsonElement>(body).GetProperty("equipo");
        CategoriaId = equipo.GetProperty("categoria_id").GetInt32();
        Codigo = equipo.GetProperty("codigo_interno").GetString() ?? "";
        Descripcion = equipo.GetProperty("descripcion").GetString();
        Notas = equipo.GetProperty("notas").GetString();
        Fecha = equipo.GetProperty("fecha_adquisicion").GetString()?.Split('T')[0];
    }

    public async Task<IActionResult> OnPostAsync(int? id)
    {
        Id = id;
        var datos = new { categoria_id = CategoriaId, codigo_interno = Codigo, descripcion = Descripcion,
            notas = Notas, fecha_adquisicion = Fecha };
        var result = id.HasValue
            ? await SendProtectedAsync(HttpMethod.Put, $"api/equipos/{id}", datos)
            : await SendProtectedAsync(HttpMethod.Post, "api/equipos", datos);
        if (result is not null) return RedirectToPage("/Equipo", new { id = id ?? JsonSerializer.Deserialize<JsonElement>(result).GetProperty("equipo_id").GetInt32() });
        Categorias = await LoadListAsync<Categoria>("api/categorias");
        return Page();
    }
}
