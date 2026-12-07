using System.Globalization;
using Microsoft.AspNetCore.Mvc;

namespace ClienteRentaTica.Pages;

public sealed class CalendarioModel(IHttpClientFactory httpClientFactory) : ClientApiPageModel(httpClientFactory)
{
    [BindProperty(SupportsGet = true)] public int Anio { get; set; } = DateTime.Today.Year;
    [BindProperty(SupportsGet = true)] public int Mes { get; set; } = DateTime.Today.Month;
    public List<IndexModel.ReservationSummary> Reservas { get; private set; } = [];
    public DateTime PrimerDia => new(Anio, Mes, 1);
    public string Titulo => PrimerDia.ToString("MMMM yyyy", CultureInfo.GetCultureInfo("es-CR"));
    public IReadOnlyList<AgendaDia> Dias
    {
        get
        {
            var primerVisible = PrimerDia.AddDays(-(((int)PrimerDia.DayOfWeek + 6) % 7));
            return Enumerable.Range(0, 42).Select(offset =>
            {
                var fecha = primerVisible.AddDays(offset);
                var reservas = Reservas.Where(r => r.FechaInicio < fecha.AddDays(1) && r.FechaFin > fecha)
                    .OrderBy(r => r.FechaInicio).ThenBy(r => r.ReservaId).ToList();
                return new AgendaDia(fecha, fecha.Month == Mes, fecha.Date == DateTime.Today, reservas);
            }).ToArray();
        }
    }

    public async Task OnGetAsync()
    {
        if (Anio is < 1900 or > 9998 || Mes is < 1 or > 12) { Anio = DateTime.Today.Year; Mes = DateTime.Today.Month; }
        if (IsAuthenticated) Reservas = await LoadListAsync<IndexModel.ReservationSummary>("api/reservas");
    }

    public sealed record AgendaDia(DateTime Fecha, bool EsDelMes, bool EsHoy, List<IndexModel.ReservationSummary> Reservas)
    {
        public IEnumerable<IndexModel.ReservationSummary> Visibles => Reservas.Take(3);
        public int Ocultas => Math.Max(0, Reservas.Count - 3);
    }
}
