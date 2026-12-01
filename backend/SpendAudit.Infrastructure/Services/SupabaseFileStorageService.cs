using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using SpendAudit.Application.Interfaces;

namespace SpendAudit.Infrastructure.Services;

public class SupabaseStorageSettings
{
    public const string Seccion = "SupabaseStorage";

    public string Url { get; set; } = string.Empty;
    public string ServiceRoleKey { get; set; } = string.Empty;
    public string Bucket { get; set; } = "comprobantes";
}

/// <summary>
/// Almacena los comprobantes en un bucket privado de Supabase Storage vía REST API.
/// Evita perder archivos en despliegues con disco efímero (como el plan gratuito de Render).
/// </summary>
public sealed class SupabaseFileStorageService : IFileStorageService, IDisposable
{
    private readonly HttpClient _http;
    private readonly bool _ownsHttp;
    private readonly string _bucket;
    private readonly SemaphoreSlim _bucketLock = new(1, 1);
    private bool _bucketVerificado;

    public SupabaseFileStorageService(SupabaseStorageSettings settings, HttpClient? httpClient = null)
    {
        if (string.IsNullOrWhiteSpace(settings.Url))
            throw new InvalidOperationException("Falta 'SupabaseStorage__Url' para usar Supabase Storage.");
        if (string.IsNullOrWhiteSpace(settings.ServiceRoleKey))
            throw new InvalidOperationException("Falta 'SupabaseStorage__ServiceRoleKey' para usar Supabase Storage.");

        _bucket = string.IsNullOrWhiteSpace(settings.Bucket) ? "comprobantes" : settings.Bucket.Trim();
        _ownsHttp = httpClient is null;
        _http = httpClient ?? new HttpClient(new SocketsHttpHandler
        {
            PooledConnectionLifetime = TimeSpan.FromMinutes(2)
        });

        _http.BaseAddress = new Uri(settings.Url.TrimEnd('/') + "/");
        _http.DefaultRequestHeaders.Authorization =
            new AuthenticationHeaderValue("Bearer", settings.ServiceRoleKey.Trim());
        _http.DefaultRequestHeaders.Remove("apikey");
        _http.DefaultRequestHeaders.Add("apikey", settings.ServiceRoleKey.Trim());
    }

    public async Task<string> GuardarAsync(
        Stream contenido, string extension, Guid empresaId, Guid usuarioId, CancellationToken ct = default)
    {
        var ext = extension.ToLowerInvariant();
        var clave = $"{empresaId}/{usuarioId}/{Guid.NewGuid()}{ext}";

        await AsegurarBucketPrivadoAsync(ct);

        using var buffer = new MemoryStream();
        await contenido.CopyToAsync(buffer, ct);
        var bytes = buffer.ToArray();

        using var req = CrearRequestSubida(clave, bytes, ContentTypeDe(ext));
        using var resp = await _http.SendAsync(req, ct);

        // Si el bucket se borró manualmente después del arranque, reintenta creándolo una vez.
        if (resp.StatusCode is HttpStatusCode.NotFound or HttpStatusCode.BadRequest)
        {
            var body = await resp.Content.ReadAsStringAsync(ct);
            if (body.Contains("Bucket not found", StringComparison.OrdinalIgnoreCase))
            {
                _bucketVerificado = false;
                await AsegurarBucketPrivadoAsync(ct);
                using var retryReq = CrearRequestSubida(clave, bytes, ContentTypeDe(ext));
                using var retryResp = await _http.SendAsync(retryReq, ct);
                retryResp.EnsureSuccessStatusCode();
                return clave;
            }
        }

        resp.EnsureSuccessStatusCode();
        return clave;
    }

    public async Task<Stream?> AbrirAsync(string clave, CancellationToken ct = default)
    {
        using var resp = await _http.GetAsync(RutaObjeto(clave), HttpCompletionOption.ResponseHeadersRead, ct);
        if (resp.StatusCode == HttpStatusCode.NotFound) return null;

        // Supabase puede responder 400 cuando el objeto no existe en algunos proyectos.
        if (resp.StatusCode == HttpStatusCode.BadRequest)
        {
            var body = await resp.Content.ReadAsStringAsync(ct);
            if (body.Contains("not_found", StringComparison.OrdinalIgnoreCase) ||
                body.Contains("Object not found", StringComparison.OrdinalIgnoreCase))
                return null;
            throw new HttpRequestException($"Error al descargar comprobante ({(int)resp.StatusCode}): {body}");
        }

        resp.EnsureSuccessStatusCode();
        var memoria = new MemoryStream();
        await resp.Content.CopyToAsync(memoria, ct);
        memoria.Position = 0;
        return memoria;
    }

    public async Task EliminarAsync(string clave, CancellationToken ct = default)
    {
        using var resp = await _http.DeleteAsync(RutaObjeto(clave), ct);
        if (resp.StatusCode == HttpStatusCode.NotFound) return;
        resp.EnsureSuccessStatusCode();
    }

    private HttpRequestMessage CrearRequestSubida(string clave, byte[] bytes, string contentType)
    {
        var req = new HttpRequestMessage(HttpMethod.Post, RutaObjeto(clave));
        req.Headers.Add("x-upsert", "true");
        req.Content = new ByteArrayContent(bytes);
        req.Content.Headers.ContentType = new MediaTypeHeaderValue(contentType);
        return req;
    }

    private string RutaObjeto(string clave)
    {
        var limpia = clave.TrimStart('/');
        var segmentos = limpia.Split('/', StringSplitOptions.RemoveEmptyEntries)
            .Select(Uri.EscapeDataString);
        return $"storage/v1/object/{Uri.EscapeDataString(_bucket)}/{string.Join('/', segmentos)}";
    }

    private async Task AsegurarBucketPrivadoAsync(CancellationToken ct)
    {
        if (_bucketVerificado) return;

        await _bucketLock.WaitAsync(ct);
        try
        {
            if (_bucketVerificado) return;

            using var getResp = await _http.GetAsync($"storage/v1/bucket/{Uri.EscapeDataString(_bucket)}", ct);
            if (getResp.IsSuccessStatusCode)
            {
                _bucketVerificado = true;
                return;
            }

            using var createResp = await _http.PostAsJsonAsync(
                "storage/v1/bucket",
                new { id = _bucket, name = _bucket, @public = false },
                new JsonSerializerOptions(JsonSerializerDefaults.Web),
                ct);

            // 409 Conflict significa que otra instancia lo creó en paralelo.
            if (createResp.IsSuccessStatusCode || createResp.StatusCode == HttpStatusCode.Conflict)
                _bucketVerificado = true;
            else
                createResp.EnsureSuccessStatusCode();
        }
        finally
        {
            _bucketLock.Release();
        }
    }

    private static string ContentTypeDe(string extension) => extension switch
    {
        ".pdf" => "application/pdf",
        ".jpg" or ".jpeg" => "image/jpeg",
        ".png" => "image/png",
        _ => "application/octet-stream"
    };

    public void Dispose()
    {
        _bucketLock.Dispose();
        if (_ownsHttp) _http.Dispose();
    }
}
