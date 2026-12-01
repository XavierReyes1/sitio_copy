using System.Net;
using System.Text;
using SpendAudit.Infrastructure.Services;

namespace SpendAudit.Tests;

public class SupabaseFileStorageServiceTests
{
    private sealed class StubHandler : HttpMessageHandler
    {
        private readonly Func<HttpRequestMessage, HttpResponseMessage> _responder;
        public List<(HttpMethod Method, string Path)> Requests { get; } = new();

        public StubHandler(Func<HttpRequestMessage, HttpResponseMessage> responder) => _responder = responder;

        protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage request, CancellationToken cancellationToken)
        {
            Requests.Add((request.Method, request.RequestUri!.PathAndQuery));
            return Task.FromResult(_responder(request));
        }
    }

    private static SupabaseStorageSettings Settings() => new()
    {
        Url = "https://ejemplo.supabase.co",
        ServiceRoleKey = "service-role-secret",
        Bucket = "comprobantes"
    };

    [Fact]
    public async Task GuardarAsync_CreaBucketPrivadoSiNoExisteYSubeElArchivo()
    {
        var handler = new StubHandler(req =>
        {
            if (req.Method == HttpMethod.Get && req.RequestUri!.PathAndQuery == "/storage/v1/bucket/comprobantes")
                return new HttpResponseMessage(HttpStatusCode.NotFound);
            if (req.Method == HttpMethod.Post && req.RequestUri!.PathAndQuery == "/storage/v1/bucket")
                return new HttpResponseMessage(HttpStatusCode.OK);
            if (req.Method == HttpMethod.Post && req.RequestUri!.PathAndQuery.StartsWith("/storage/v1/object/comprobantes/"))
                return new HttpResponseMessage(HttpStatusCode.OK);
            return new HttpResponseMessage(HttpStatusCode.BadRequest);
        });

        using var service = new SupabaseFileStorageService(Settings(), new HttpClient(handler));
        await using var contenido = new MemoryStream(Encoding.UTF8.GetBytes("%PDF-1.4"));

        var empresaId = Guid.NewGuid();
        var usuarioId = Guid.NewGuid();
        var clave = await service.GuardarAsync(contenido, ".PDF", empresaId, usuarioId);

        Assert.StartsWith($"{empresaId}/{usuarioId}/", clave);
        Assert.EndsWith(".pdf", clave);
        Assert.Contains(handler.Requests, r => r.Method == HttpMethod.Post && r.Path == "/storage/v1/bucket");
        Assert.Contains(handler.Requests, r => r.Method == HttpMethod.Post && r.Path == $"/storage/v1/object/comprobantes/{clave}");
    }

    [Fact]
    public async Task AbrirAsync_DevuelveNullCuandoNoExiste()
    {
        var handler = new StubHandler(_ => new HttpResponseMessage(HttpStatusCode.NotFound));
        using var service = new SupabaseFileStorageService(Settings(), new HttpClient(handler));

        var resultado = await service.AbrirAsync("empresa/usuario/inexistente.pdf");

        Assert.Null(resultado);
    }

    [Fact]
    public async Task AbrirAsync_DevuelveContenidoCuandoExiste()
    {
        var esperado = Encoding.UTF8.GetBytes("contenido-factura");
        var handler = new StubHandler(_ => new HttpResponseMessage(HttpStatusCode.OK)
        {
            Content = new ByteArrayContent(esperado)
        });
        using var service = new SupabaseFileStorageService(Settings(), new HttpClient(handler));

        await using var stream = await service.AbrirAsync("e/u/f.pdf");
        Assert.NotNull(stream);

        using var reader = new MemoryStream();
        await stream!.CopyToAsync(reader);
        Assert.Equal(esperado, reader.ToArray());
    }

    [Fact]
    public async Task EliminarAsync_Ignora404()
    {
        var handler = new StubHandler(_ => new HttpResponseMessage(HttpStatusCode.NotFound));
        using var service = new SupabaseFileStorageService(Settings(), new HttpClient(handler));

        var ex = await Record.ExceptionAsync(() => service.EliminarAsync("e/u/f.pdf"));
        Assert.Null(ex);
    }
}
