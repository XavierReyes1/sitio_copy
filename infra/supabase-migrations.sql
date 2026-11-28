CREATE TABLE IF NOT EXISTS "__EFMigrationsHistory" (
    "MigrationId" character varying(150) NOT NULL,
    "ProductVersion" character varying(32) NOT NULL,
    CONSTRAINT "PK___EFMigrationsHistory" PRIMARY KEY ("MigrationId")
);

START TRANSACTION;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "Empresas" (
        "Id" uuid NOT NULL,
        "NombreRazonSocial" character varying(200) NOT NULL,
        "RTN" character varying(14) NOT NULL,
        "EstadoSuscripcion" character varying(20) NOT NULL,
        "FechaCreacion" timestamp with time zone NOT NULL,
        CONSTRAINT "PK_Empresas" PRIMARY KEY ("Id")
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "PoliticasGasto" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "DiasVigenciaMaxima" integer NOT NULL,
        "Activa" boolean NOT NULL,
        "FechaActualizacion" timestamp with time zone NOT NULL,
        CONSTRAINT "PK_PoliticasGasto" PRIMARY KEY ("Id"),
        CONSTRAINT "CK_PoliticasGasto_Vigencia" CHECK ("DiasVigenciaMaxima" BETWEEN 1 AND 365),
        CONSTRAINT "FK_PoliticasGasto_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "Puestos" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "Nombre" character varying(100) NOT NULL,
        CONSTRAINT "PK_Puestos" PRIMARY KEY ("Id"),
        CONSTRAINT "FK_Puestos_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "TerminosRestringidos" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "PoliticaId" uuid NOT NULL,
        "Termino" character varying(60) NOT NULL,
        CONSTRAINT "PK_TerminosRestringidos" PRIMARY KEY ("Id"),
        CONSTRAINT "FK_TerminosRestringidos_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT,
        CONSTRAINT "FK_TerminosRestringidos_PoliticasGasto_PoliticaId" FOREIGN KEY ("PoliticaId") REFERENCES "PoliticasGasto" ("Id") ON DELETE CASCADE
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "TopesPuesto" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "PoliticaId" uuid NOT NULL,
        "PuestoId" uuid NOT NULL,
        "TopeDiarioHNL" numeric(18,2) NOT NULL,
        CONSTRAINT "PK_TopesPuesto" PRIMARY KEY ("Id"),
        CONSTRAINT "CK_TopesPuesto_Tope" CHECK ("TopeDiarioHNL" > 0),
        CONSTRAINT "FK_TopesPuesto_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT,
        CONSTRAINT "FK_TopesPuesto_PoliticasGasto_PoliticaId" FOREIGN KEY ("PoliticaId") REFERENCES "PoliticasGasto" ("Id") ON DELETE CASCADE,
        CONSTRAINT "FK_TopesPuesto_Puestos_PuestoId" FOREIGN KEY ("PuestoId") REFERENCES "Puestos" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "Usuarios" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "PuestoId" uuid,
        "NombreCompleto" character varying(150) NOT NULL,
        "Email" character varying(200) NOT NULL,
        "PasswordHash" character varying(100) NOT NULL,
        "Rol" character varying(20) NOT NULL,
        "Activo" boolean NOT NULL,
        CONSTRAINT "PK_Usuarios" PRIMARY KEY ("Id"),
        CONSTRAINT "CK_Usuarios_Rol" CHECK ("Rol" IN ('Admin','Empleado','Auditor')),
        CONSTRAINT "FK_Usuarios_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT,
        CONSTRAINT "FK_Usuarios_Puestos_PuestoId" FOREIGN KEY ("PuestoId") REFERENCES "Puestos" ("Id") ON DELETE SET NULL
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "LotesLiquidacion" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "UsuarioId" uuid NOT NULL,
        "Descripcion" character varying(200) NOT NULL,
        "FechaLiquidacion" timestamp with time zone NOT NULL,
        CONSTRAINT "PK_LotesLiquidacion" PRIMARY KEY ("Id"),
        CONSTRAINT "FK_LotesLiquidacion_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT,
        CONSTRAINT "FK_LotesLiquidacion_Usuarios_UsuarioId" FOREIGN KEY ("UsuarioId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "Comprobantes" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "UsuarioId" uuid NOT NULL,
        "LoteId" uuid,
        "TipoArchivo" character varying(10) NOT NULL,
        "NombreArchivoOriginal" character varying(255) NOT NULL,
        "UrlArchivo" character varying(300) NOT NULL,
        "NumeroFactura" character varying(30),
        "CAI" character varying(40),
        "ProveedorRTN" character varying(14),
        "FechaEmision" date,
        "MontoTotal" numeric(18,2),
        "ISV" numeric(18,2),
        "TextoExtraido" text,
        "Estado" character varying(20) NOT NULL,
        "ResultadoAuditoria" character varying(20),
        "FechaCarga" timestamp with time zone NOT NULL,
        CONSTRAINT "PK_Comprobantes" PRIMARY KEY ("Id"),
        CONSTRAINT "CK_Comprobantes_Estado" CHECK ("Estado" IN ('Borrador','Liquidado')),
        CONSTRAINT "CK_Comprobantes_Monto" CHECK ("MontoTotal" IS NULL OR "MontoTotal" >= 0),
        CONSTRAINT "CK_Comprobantes_Resultado" CHECK ("ResultadoAuditoria" IS NULL OR "ResultadoAuditoria" IN ('Verde','Amarillo','Rojo')),
        CONSTRAINT "FK_Comprobantes_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT,
        CONSTRAINT "FK_Comprobantes_LotesLiquidacion_LoteId" FOREIGN KEY ("LoteId") REFERENCES "LotesLiquidacion" ("Id") ON DELETE SET NULL,
        CONSTRAINT "FK_Comprobantes_Usuarios_UsuarioId" FOREIGN KEY ("UsuarioId") REFERENCES "Usuarios" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "DetalleItems" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "ComprobanteId" uuid NOT NULL,
        "Descripcion" character varying(200) NOT NULL,
        "Subtotal" numeric(18,2) NOT NULL,
        "EsRestringido" boolean NOT NULL,
        CONSTRAINT "PK_DetalleItems" PRIMARY KEY ("Id"),
        CONSTRAINT "FK_DetalleItems_Comprobantes_ComprobanteId" FOREIGN KEY ("ComprobanteId") REFERENCES "Comprobantes" ("Id") ON DELETE CASCADE,
        CONSTRAINT "FK_DetalleItems_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE TABLE "HallazgosAuditoria" (
        "Id" uuid NOT NULL,
        "EmpresaId" uuid NOT NULL,
        "ComprobanteId" uuid NOT NULL,
        "Regla" character varying(30) NOT NULL,
        "Severidad" character varying(20) NOT NULL,
        "Detalle" character varying(500) NOT NULL,
        CONSTRAINT "PK_HallazgosAuditoria" PRIMARY KEY ("Id"),
        CONSTRAINT "FK_HallazgosAuditoria_Comprobantes_ComprobanteId" FOREIGN KEY ("ComprobanteId") REFERENCES "Comprobantes" ("Id") ON DELETE CASCADE,
        CONSTRAINT "FK_HallazgosAuditoria_Empresas_EmpresaId" FOREIGN KEY ("EmpresaId") REFERENCES "Empresas" ("Id") ON DELETE RESTRICT
    );
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Comprobantes_EmpresaId" ON "Comprobantes" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Comprobantes_EmpresaId_UsuarioId_Estado" ON "Comprobantes" ("EmpresaId", "UsuarioId", "Estado");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Comprobantes_EmpresaId_UsuarioId_FechaEmision" ON "Comprobantes" ("EmpresaId", "UsuarioId", "FechaEmision");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Comprobantes_LoteId" ON "Comprobantes" ("LoteId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Comprobantes_UsuarioId" ON "Comprobantes" ("UsuarioId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "UX_Comprobantes_FacturaAceptada" ON "Comprobantes" ("EmpresaId", "ProveedorRTN", "NumeroFactura") WHERE "ResultadoAuditoria" IN ('Verde','Amarillo');
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_DetalleItems_ComprobanteId" ON "DetalleItems" ("ComprobanteId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_DetalleItems_EmpresaId" ON "DetalleItems" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "IX_Empresas_RTN" ON "Empresas" ("RTN");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_HallazgosAuditoria_ComprobanteId" ON "HallazgosAuditoria" ("ComprobanteId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_HallazgosAuditoria_EmpresaId" ON "HallazgosAuditoria" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_LotesLiquidacion_EmpresaId" ON "LotesLiquidacion" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_LotesLiquidacion_EmpresaId_UsuarioId_FechaLiquidacion" ON "LotesLiquidacion" ("EmpresaId", "UsuarioId", "FechaLiquidacion");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_LotesLiquidacion_UsuarioId" ON "LotesLiquidacion" ("UsuarioId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "UX_PoliticasGasto_Activa" ON "PoliticasGasto" ("EmpresaId") WHERE "Activa" = TRUE;
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Puestos_EmpresaId" ON "Puestos" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "IX_Puestos_EmpresaId_Nombre" ON "Puestos" ("EmpresaId", "Nombre");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_TerminosRestringidos_EmpresaId" ON "TerminosRestringidos" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "IX_TerminosRestringidos_PoliticaId_Termino" ON "TerminosRestringidos" ("PoliticaId", "Termino");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_TopesPuesto_EmpresaId" ON "TopesPuesto" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "IX_TopesPuesto_PoliticaId_PuestoId" ON "TopesPuesto" ("PoliticaId", "PuestoId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_TopesPuesto_PuestoId" ON "TopesPuesto" ("PuestoId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE UNIQUE INDEX "IX_Usuarios_Email" ON "Usuarios" ("Email");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Usuarios_EmpresaId" ON "Usuarios" ("EmpresaId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Usuarios_EmpresaId_Rol" ON "Usuarios" ("EmpresaId", "Rol");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    CREATE INDEX "IX_Usuarios_PuestoId" ON "Usuarios" ("PuestoId");
    END IF;
END $EF$;

DO $EF$
BEGIN
    IF NOT EXISTS(SELECT 1 FROM "__EFMigrationsHistory" WHERE "MigrationId" = '20261110225218_Inicial') THEN
    INSERT INTO "__EFMigrationsHistory" ("MigrationId", "ProductVersion")
    VALUES ('20261110225218_Inicial', '10.0.15');
    END IF;
END $EF$;
COMMIT;

