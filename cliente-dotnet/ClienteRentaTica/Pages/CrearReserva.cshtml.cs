using System.ComponentModel.DataAnnotations;
using System.Globalization;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc;

namespace ClienteRentaTica.Pages;

public sealed class CrearReservaModel(IHttpClientFactory httpClientFactory) : ClientApiPageModel(httpClientFactory)
{
    [BindProperty] public IndexModel.ReservationInput Reserva { get; set; } = new();
    public List<IndexModel.CustomerOption> Clientes { get; private set; } = [];
    public List<IndexModel.EquipmentOption> EquiposDisponibles { get; private set; } = [];
    public bool DisponibilidadConsultada { get; private set; }
    public string? StatusMessage { get; private set; }

    public async Task OnGetAsync(DateOnly? fecha, int? clienteId)
    {
        SetDefaults();
        if (fecha is DateOnly dia && dia > DateOnly.FromDateTime(DateTime.Today) && dia.Year <= 9998)
        {
            Reserva.TipoReserva = "Anticipada";
            Reserva.FechaInicio = dia.ToDateTime(new TimeOnly(8, 0));
            Reserva.FechaFin = Reserva.FechaInicio.AddHours(2);
        }
        await LoadReferenceDataAsync();
        if (clienteId.HasValue && Clientes.Any(c => c.UsuarioId == clienteId.Value))
            Reserva.ClienteId = clienteId.Value;
    }

    public async Task<IActionResult> OnPostDisponibilidadAsync()
    {
        ModelState.Remove("Reserva.ClienteId");
        ModelState.Remove("Reserva.EquipoId");
        Reserva.EquipoId = 0;
        await LoadReferenceDataAsync();
        DisponibilidadConsultada = ErrorMessage is null;
        return Page();
    }

    public async Task<IActionResult> OnPostCrearAsync()
    {
        if (!ModelState.IsValid)
        {
            ErrorMessage = "Revisa el cliente, el equipo y las fechas antes de crear la reserva.";
            await LoadReferenceDataAsync();
            return Page();
        }

        var result = await SendProtectedAsync(HttpMethod.Post, "api/reservas", new
        {
            cliente_id = Reserva.ClienteId,
            equipo_ids = new[] { Reserva.EquipoId },
            tipo_reserva = Reserva.TipoReserva,
            fecha_inicio = Reserva.FechaInicio,
            fecha_fin = Reserva.FechaFin
        });
        if (result is null)
        {
            await LoadReferenceDataAsync();
            return Page();
        }
        using var created = JsonDocument.Parse(result);
        return RedirectToPage("/Reserva", new { id = created.RootElement.GetProperty("reserva_id").GetInt32() });
    }

    private void SetDefaults()
    {
        if (Reserva.FechaInicio == default) Reserva.FechaInicio = DateTime.Now.AddMinutes(-1);
        if (Reserva.FechaFin == default) Reserva.FechaFin = DateTime.Now.AddHours(2);
        if (string.IsNullOrWhiteSpace(Reserva.TipoReserva)) Reserva.TipoReserva = "Walk-in";
    }

    private async Task LoadReferenceDataAsync()
    {
        Clientes = [];
        EquiposDisponibles = [];
        if (!IsAuthenticated) return;
        Clientes = await LoadListAsync<IndexModel.CustomerOption>("api/clientes");
        if (Reserva.TipoReserva == "Anticipada")
        {
            if (Reserva.FechaInicio == default || Reserva.FechaFin <= Reserva.FechaInicio)
            {
                ErrorMessage ??= "Indica un rango válido para consultar la disponibilidad.";
                return;
            }
            var inicio = Uri.EscapeDataString(Reserva.FechaInicio.ToString("yyyy-MM-ddTHH:mm:ss", CultureInfo.InvariantCulture));
            var fin = Uri.EscapeDataString(Reserva.FechaFin.ToString("yyyy-MM-ddTHH:mm:ss", CultureInfo.InvariantCulture));
            EquiposDisponibles = await LoadListAsync<IndexModel.EquipmentOption>($"api/equipos/disponibilidad?fecha_inicio={inicio}&fecha_fin={fin}");
        }
        else
        {
            EquiposDisponibles = await LoadListAsync<IndexModel.EquipmentOption>("api/equipos?estado=Disponible");
        }
    }
}
