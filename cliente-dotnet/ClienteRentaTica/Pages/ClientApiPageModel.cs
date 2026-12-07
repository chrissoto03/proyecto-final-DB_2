using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.RazorPages;

namespace ClienteRentaTica.Pages;

public abstract class ClientApiPageModel(IHttpClientFactory httpClientFactory) : PageModel
{
    protected const string TokenKey = "rentatica-api-token";
    protected readonly IHttpClientFactory HttpClientFactory = httpClientFactory;
    public bool IsAuthenticated => !string.IsNullOrWhiteSpace(HttpContext.Session.GetString(TokenKey));
    public string? ErrorMessage { get; protected set; }

    protected async Task<string?> SendProtectedAsync(HttpMethod method, string path, object? payload = null)
    {
        var token = HttpContext.Session.GetString(TokenKey);
        if (string.IsNullOrWhiteSpace(token))
        {
            ErrorMessage = "Inicia sesión antes de usar esta sección.";
            return null;
        }

        try
        {
            var client = HttpClientFactory.CreateClient("RentaTicaApi");
            using var request = new HttpRequestMessage(method, path);
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
            if (payload is not null) request.Content = JsonContent.Create(payload);
            using var response = await client.SendAsync(request);
            var body = await response.Content.ReadAsStringAsync();

            if (response.StatusCode == HttpStatusCode.Unauthorized)
            {
                HttpContext.Session.Clear();
                ErrorMessage = "La sesión venció o ya no es válida. Inicia sesión otra vez.";
                return null;
            }
            if (!response.IsSuccessStatusCode)
            {
                ErrorMessage = ReadApiError(body) ?? "El API respondió con HTTP " + (int)response.StatusCode + ".";
                return null;
            }
            return body;
        }
        catch (HttpRequestException)
        {
            ErrorMessage = "No se pudo contactar al API. Confirma que esté activo en http://localhost:3000.";
            return null;
        }
        catch (JsonException)
        {
            ErrorMessage = "El API respondió con un formato JSON inesperado.";
            return null;
        }
    }

    protected async Task<List<T>> LoadListAsync<T>(string path)
    {
        var body = await SendProtectedAsync(HttpMethod.Get, path);
        if (body is null) return [];
        try
        {
            using var document = JsonDocument.Parse(body);
            return document.RootElement.TryGetProperty("datos", out var data) && data.ValueKind == JsonValueKind.Array
                ? JsonSerializer.Deserialize<List<T>>(data.GetRawText()) ?? []
                : [];
        }
        catch (JsonException)
        {
            ErrorMessage = "No se pudieron leer los datos del API.";
            return [];
        }
    }

    protected static string? ReadApiError(string body)
    {
        try
        {
            using var document = JsonDocument.Parse(body);
            return document.RootElement.TryGetProperty("error", out var error) ? error.GetString() : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }
}
