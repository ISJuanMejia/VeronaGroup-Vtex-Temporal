/** THERMOS - DESCARGA DE INVENTARIO DESDE SIESA **/
DECLARE @json       NVARCHAR(MAX);
DECLARE @conexion   VARCHAR(200);
DECLARE @bd         VARCHAR(200);
DECLARE @IdBodegaERP_1      VARCHAR(5) = 'BD024';
DECLARE @IdBodegaERP_2      VARCHAR(5) = 'BD027';
DECLARE @IdBodegaShopify_1  VARCHAR(20) = '78007632091';
DECLARE @IdBodegaShopify_2  VARCHAR(20) = '81639637211';

BEGIN TRY
    SELECT TOP 1 
        @conexion = cadena_conexion,
        @bd = base_datos 
    FROM conexiones;

    -- Tablas temporales
    DECLARE @t400 TABLE (
        f400_cant_existencia_1 DECIMAL(18, 2),
        f400_cant_comprometida_1 DECIMAL(18, 2),
        f400_cant_pos_1 DECIMAL(18, 2),
        f400_rowid_item_ext VARCHAR(20),
        f400_rowid_bodega VARCHAR(20),
        f400_id_cia VARCHAR(20)
    );

    INSERT INTO @t400
    EXEC('
        SELECT
            f400_cant_existencia_1,
            f400_cant_comprometida_1,
            f400_cant_pos_1,
            f400_rowid_item_ext,
            f400_rowid_bodega,
            f400_id_cia
        FROM OPENROWSET(
            ''sqlncli'',
            ''' + @conexion + ''',
            ''
                SELECT
                    f400_cant_existencia_1,
                    f400_cant_comprometida_1,
                    f400_cant_pos_1,
                    f400_rowid_item_ext,
                    f400_rowid_bodega,
                    f400_id_cia
                FROM ' + @bd + '.dbo.t400_cm_existencia
            ''
        )'
    );

    DECLARE @t121 TABLE (
        f121_rowid VARCHAR(20),
        f121_rowid_item VARCHAR(20),
        f121_id_barras_principal VARCHAR(20)
    );

    INSERT INTO @t121
    EXEC('
        SELECT
            f121_rowid,
            f121_rowid_item,
            f121_id_barras_principal
        FROM OPENROWSET(
            ''sqlncli'',
            ''' + @conexion + ''',
            ''
                SELECT
                    f121_rowid,
                    f121_rowid_item,
                    f121_id_barras_principal
                FROM ' + @bd + '.dbo.t121_mc_items_extensiones
                WHERE f121_id_barras_principal IS NOT NULL
            ''
        )'
    );

    DECLARE @t150 TABLE (
        f150_rowid VARCHAR(20),
        f150_id VARCHAR(20),
        f150_id_cia VARCHAR(20)
    );

    INSERT INTO @t150
    EXEC('
        SELECT
            f150_rowid,
            f150_id,
            f150_id_cia
        FROM OPENROWSET(
            ''sqlncli'',
            ''' + @conexion + ''',
            ''
                SELECT
                    f150_rowid,
                    f150_id,
                    f150_id_cia
                FROM ' + @bd + '.dbo.t150_mc_bodegas
                WHERE
                    f150_id = ''''' + @IdBodegaERP_1 + '''''
                    OR
                    f150_id = ''''' + @IdBodegaERP_2 + '''''
            ''
        )'
    );

    SELECT
        f400_cant_existencia_1      =   CAST(ISNULL(f400_cant_existencia_1, 0) AS INT),
        f400_cant_comprometida_1    =   CAST(ISNULL(f400_cant_comprometida_1, 0) AS INT),
        f400_cant_pos_1             =   CAST(ISNULL(f400_cant_pos_1, 0) AS INT),
        f121_id_barras_principal,
        f150_id,
        id_location                 = 
            CASE
                WHEN f150_id = @IdBodegaERP_1 THEN @IdBodegaShopify_1
                WHEN f150_id = @IdBodegaERP_2 THEN @IdBodegaShopify_2
            END
    FROM @t121 AS t121
    INNER JOIN @t400 AS t400 ON t121.f121_rowid = t400.f400_rowid_item_ext
    INNER JOIN @t150 AS t150 ON 
        t400.f400_rowid_item_ext = t121.f121_rowid
        AND
        t400.f400_rowid_bodega = t150.f150_rowid
END TRY
BEGIN CATCH
    DECLARE @ErrorMessage NVARCHAR(4000) = ERROR_MESSAGE();
    DECLARE @ErrorSeverity INT = ERROR_SEVERITY();
    DECLARE @ErrorState INT = ERROR_STATE();

    SELECT
        CAST(1 AS BIT) AS indicaError,
        CONCAT('Error: ', @ErrorMessage, ' Severity: ', @ErrorSeverity, ' State: ', @ErrorState) AS descripcionError;
END CATCH;