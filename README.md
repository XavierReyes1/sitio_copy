# SpendAudit

SpendAudit es una aplicación web SaaS multiempresa para registrar, organizar y auditar comprobantes de gastos. Los empleados cargan facturas a un álbum y las liquidan en lotes; el sistema compara cada comprobante con la política de su empresa y muestra un resultado **Verde, Amarillo o Rojo**.

Proyecto académico desarrollado por fases. El repositorio incluye una API .NET, un cliente React y configuración para desarrollo local con Docker y despliegue del frontend/backend en servicios cloud.

## Funcionalidades

- Registro de empresa con creación de su usuario Administrador y política inicial.
- Inicio de sesión con JWT y autorización por rol: `Admin`, `Empleado` y `Auditor`.
- Administración de puestos y usuarios de la empresa.
- Configuración de la política: vigencia máxima, topes diarios por puesto y términos restringidos.
- Álbum de comprobantes PDF, JPG y PNG; validación del archivo y campos editables.
- Lectura de texto de PDFs y OCR de imágenes en el navegador con Tesseract.js.
- Liquidación atómica de uno o más borradores y consulta del resultado/historial de lotes.
- Aislamiento de datos entre empresas (tenants).

### Reglas del semáforo

| Resultado | Ejemplos |
|---|---|
| **Rojo** | Factura duplicada dentro de la empresa o presencia de un término restringido. |
| **Amarillo** | Factura fuera de la vigencia máxima o gasto diario por encima del tope del puesto. |
| **Verde** | Sin hallazgos. |

Las reglas de auditoría son resultados de negocio, no errores HTTP. La liquidación valida que los comprobantes tengan los datos requeridos y guarda el lote en una sola operación.

## Tecnologías

- **Backend:** .NET 10, ASP.NET Core Web API, Clean Architecture, Entity Framework Core, PostgreSQL, JWT, BCrypt, FluentValidation y PdfPig.
- **Frontend:** React, TypeScript, Vite, Tailwind CSS, React Hook Form, Zod, Axios y Vitest.
- **OCR en imágenes:** Tesseract.js en el navegador; requiere conexión durante la primera descarga del motor y los datos de idioma español.
- **Infraestructura:** Docker Compose, Supabase PostgreSQL, Render para la API y Vercel para el SPA.

## Estructura del repositorio

```text
SpendAudit/
├── backend/
│   ├── SpendAudit.Domain/             # Entidades, enums y contratos del dominio
│   ├── SpendAudit.Application/        # Casos de uso, DTOs, validadores e interfaces
│   ├── SpendAudit.Infrastructure/     # EF Core, PostgreSQL, repositorios y servicios
│   ├── SpendAudit.API/                # Controladores, configuración y middleware HTTP
│   ├── SpendAudit.Tests/              # Pruebas xUnit del parser y motor de auditoría
│   ├── Dockerfile                     # Publicación multi-stage de la API
│   ├── .dockerignore
│   └── SpendAudit.http                # Peticiones manuales de API
├── frontend/
│   ├── src/core/                      # Cliente HTTP, sesión, utilidades y UI compartida
│   ├── src/features/                  # Auth, usuarios, políticas y gastos
│   ├── src/router/                    # Rutas y guardias por autenticación/rol
│   ├── Dockerfile                     # Build Vite + Nginx SPA
│   ├── nginx.conf                     # Fallback SPA y caché de assets
│   └── vercel.json                    # Fallback SPA para React Router
├── .github/workflows/ci.yml           # CI con pruebas y build en push/PR a main
├── render.yaml                        # Blueprint de Render para el backend Docker
└── infra/
    ├── docker-compose.yml             # Sistema completo (db + api + frontend) en local
    ├── .env.example                   # Variables de Docker local
    └── supabase-migrations.sql        # SQL generado desde migraciones EF Core
```

La regla de dependencias del backend es `API → Application → Domain` e `Infrastructure → Application → Domain`. El dominio no depende de Entity Framework ni de la API.

## Requisitos

- .NET SDK 10.
- Node.js compatible con la versión de Vite del proyecto y pnpm.
- Docker Desktop si se desea ejecutar PostgreSQL y la API en contenedores.
- Para despliegue: proyectos/cuentas de Supabase, Render y Vercel.

## Ejecución local con Docker

Desde PowerShell, en la raíz del repositorio, crea la configuración local:

```powershell
Copy-Item infra\.env.example infra\.env
```

Edita `infra/.env` y cambia `POSTGRES_PASSWORD` y `JWT_KEY`. Luego inicia los tres servicios:

```powershell
Set-Location infra
docker compose up --build -d
docker compose ps
```

- **Frontend (SPA):** `http://localhost:5173`
- **API:** `http://localhost:5080` (`http://localhost:5080/health` debe devolver `{"estado":"ok"}`)
- **PostgreSQL:** puerto `5432` (o `DB_PORT`)

Compose espera a que PostgreSQL esté saludable, aplica las migraciones de EF Core al iniciar, espera a que la API esté saludable antes de levantar el frontend y persiste base y archivos en volúmenes Docker. Scalar/OpenAPI se expone en Development, no en la configuración Docker de Production.

Ejecuta los comandos `docker compose` desde `infra/`, donde están el Compose y su archivo `.env`.

Para detener los servicios preservando datos:

```powershell
docker compose down
```

Para borrar también los datos persistidos, elimina los volúmenes (acción destructiva):

```powershell
docker compose down --volumes
```

## Ejecución local sin Docker para la API

Se puede usar PostgreSQL local o levantar solo la base con Compose:

```powershell
Set-Location infra
docker compose up -d db
```

Copia `backend/SpendAudit.API/.env.example` a `backend/SpendAudit.API/.env` y configura la cadena local y `Jwt__Key`. Ejecuta los comandos de EF desde el directorio de la API para que también encuentre ese `.env`:

```powershell
Set-Location backend\SpendAudit.API
dotnet tool restore
dotnet tool run dotnet-ef database update --project ..\SpendAudit.Infrastructure --startup-project .
dotnet run
```

La API usa `http://localhost:5080` con el perfil local. No copies secretos a `appsettings.json`.

## Ejecución del frontend

Desde otra terminal:

```powershell
Set-Location frontend
Copy-Item .env.example .env
pnpm install
pnpm dev
```

El cliente queda en `http://localhost:5173`. La variable local `VITE_API_BASE_URL` en `frontend/.env` debe apuntar a `http://localhost:5080/api/v1`. Vite lee las variables al arrancar; reinicia el servidor si cambias `.env`.

## Pruebas y compilación

Backend, desde `backend/`:

```powershell
dotnet test SpendAudit.sln
dotnet build SpendAudit.sln --configuration Release
```

Frontend, desde `frontend/`:

```powershell
pnpm test
pnpm build
```

Para probar endpoints protegidos manualmente, abre `backend/SpendAudit.http`, registra una empresa e inicia sesión para obtener un JWT.

## API principal

Prefijo: `/api/v1`.

| Método | Ruta | Acceso/uso |
|---|---|---|
| `POST` | `/auth/registro-empresa` | Registro de empresa y administrador inicial. |
| `POST` | `/auth/login` | Inicio de sesión; devuelve JWT. |
| `GET`, `POST` | `/puestos` | Consultar puestos (Admin/Auditor) y crear (Admin). |
| `GET`, `POST` | `/usuarios` | Listar y crear usuarios (Admin). |
| `GET`, `PUT` | `/politicas` | Consultar (Admin/Auditor) y modificar (Admin) la política. |
| `POST` | `/gastos/borrador` | Cargar comprobante multipart (Empleado/Admin). |
| `GET` | `/gastos/album` | Consultar borradores propios. |
| `GET`, `PUT`, `DELETE` | `/gastos/{id}` | Consultar, editar o eliminar un borrador propio. |
| `GET` | `/gastos/{id}/archivo` | Descargar archivo con autenticación y aislamiento por empresa. |
| `POST` | `/gastos/liquidar-lote` | Auditar y liquidar comprobantes seleccionados. |
| `GET` | `/gastos/lotes` | Consultar lotes según rol. |
| `GET` | `/gastos/lotes/{id}` | Consultar detalle de lote. |
| `GET` | `/health` | Comprobación de disponibilidad, anónima. |

Los errores de validación devuelven HTTP 400 con una lista de `propertyName` y `errorMessage`; los errores de negocio devuelven un objeto `{ "mensaje": "..." }`. Los detalles internos de errores HTTP 500 se registran en los logs del backend y no se exponen al cliente.

## Seguridad y aislamiento multiempresa

- El JWT firmado (HS256) incluye identidad, `empresaId` y rol. Está firmado, no cifrado; no debe tratarse como almacén de información secreta.
- `HttpCurrentTenantService` obtiene el tenant de los claims validados. Las operaciones normales no aceptan `EmpresaId` desde el cliente.
- EF Core aplica filtros globales por empresa a las entidades tenant-scoped. Al guardar, el `DbContext` asigna/verifica el tenant.
- Un recurso de otra empresa se trata como inexistente (404) para no revelar su existencia.
- Las contraseñas se guardan con BCrypt. Las claves y cadenas de conexión se configuran mediante variables de entorno y no se versionan.
- Los archivos no se sirven como contenido público: la descarga pasa por un endpoint autenticado.

## Base de datos y migraciones

El esquema está definido por migraciones Code First en `backend/SpendAudit.Infrastructure/Persistence/Migrations/`. La herramienta local `dotnet-ef` está fijada en `backend/dotnet-tools.json`.

Para inicializar Supabase desde cero, se puede ejecutar `infra/supabase-migrations.sql` en el SQL Editor; fue generado desde la migración EF existente y registra la migración en `__EFMigrationsHistory`. Alternativamente, deja que la API aplique las migraciones con `Database__MigrateOnStartup=true`. **No combines ambos métodos para una base ya inicializada**; elige uno y verifica la tabla de historial antes de migrar.

En Render configura la cadena PostgreSQL de Supabase en `ConnectionStrings__PostgresConnection` (usa una opción de conexión compatible con el host y SSL requeridos por Supabase) y configura `Jwt__Key`. No compartas ni incluyas esos valores en el frontend. Para producción, revisa cuidadosamente si conviene aplicar migraciones al iniciar; coordina una sola instancia de migración durante cada despliegue.

## Despliegue cloud

### API en Render

El repositorio incluye [`render.yaml`](render.yaml) para crear el servicio directamente como Blueprint (`New + → Blueprint` en Render) o de forma manual:

1. Conecta el repositorio de GitHub y crea un Web Service con runtime **Docker** (o importa `render.yaml`).
2. Usa `backend` como Root Directory y `Dockerfile` como Dockerfile Path (`autoDeploy` conectado a `main`).
3. Configura como variables privadas:
   - `ConnectionStrings__PostgresConnection`
   - `Jwt__Key` (mínimo 32 caracteres, aleatoria y secreta; `render.yaml` la autogenera)
   - `Database__MigrateOnStartup` (`false` si el SQL/migración ya se aplicó; `true` si la instancia debe aplicar las migraciones al iniciar)
   - `Cors__AllowedOrigins` (dominio HTTPS exacto de Vercel)
   - `Storage__Provider=Supabase`
   - `SupabaseStorage__Url` (`https://<tu-proyecto>.supabase.co`)
   - `SupabaseStorage__ServiceRoleKey` (clave `service_role` del proyecto de Supabase; nunca la expongas en el frontend)
   - `SupabaseStorage__Bucket=comprobantes`
4. Comprueba `https://<servicio>.onrender.com/health`.

### Frontend en Vercel

1. Importa el mismo repositorio y configura `frontend` como Root Directory.
2. Usa el comando de build `pnpm build` y output directory `dist`.
3. Configura `VITE_API_BASE_URL=https://<servicio>.onrender.com/api/v1` en los entornos de Vercel y redepliega.
4. Añade el dominio HTTPS de Vercel a `Cors__AllowedOrigins` en Render y redepliega la API.

El nombre de variable correcto es `VITE_API_BASE_URL` (no `VITE_API_URL`). `frontend/vercel.json` ya reescribe las rutas de React Router a `index.html`.

### Almacenamiento de archivos en la nube (Supabase Storage)

En local/Docker la API usa `LocalFileStorageService` (`Storage__Provider=Local`). En producción, al configurar `Storage__Provider=Supabase` (o definir `SupabaseStorage__Url` y `SupabaseStorage__ServiceRoleKey`), la API usa `SupabaseFileStorageService`, que crea automáticamente el bucket privado `comprobantes` si no existe y guarda/descarga los archivos por API REST autenticada, evitando la pérdida de comprobantes por el disco efímero del plan gratuito de Render.

### Despliegues automáticos y CI

- **CI en GitHub Actions:** [`.github/workflows/ci.yml`](.github/workflows/ci.yml) ejecuta `dotnet build` / `dotnet test` y `pnpm typecheck` / `pnpm test` / `pnpm build` en cada `push` o `pull_request` hacia `main`.
- **CD en Render y Vercel:** Al conectar ambos proyectos a la rama `main`, cada `git push` actualiza automáticamente el backend y el frontend en producción.

## Fases del proyecto

| Fase | Alcance |
|---|---|
| 1 | Contrato y diseño inicial de la solución/API. |
| 2 | Backend .NET, modelo multiempresa, autenticación, gastos, políticas y auditoría. |
| 3 | SPA React: autenticación, administración, políticas, álbum y lotes. |
| 4 | Contenedores Docker para API y PostgreSQL en desarrollo. |
| 5 | PostgreSQL cloud, API y frontend desplegados, configuración por entorno y despliegues automáticos. |

