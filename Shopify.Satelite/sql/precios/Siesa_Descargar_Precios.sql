/** THERMOS - DESCARGAR PRECIOS DESDE SIESA **/

DECLARE @IdListaPrecio      VARCHAR(3) 	=   '001'
--DECLARE @IdPlan             VARCHAR(3)  =   '010'   /*  Habilitar si se van a clasificar productos por planes y criterios   */
--DECLARE @IdCriterioMayor    VARCHAR(4)	=   '0001'  /*  Habilitar si se van a clasificar productos por planes y criterios   */
DECLARE @IdCia              VARCHAR(3)  =   1

DECLARE @final TABLE(
    id_variante VARCHAR(50)
    ,sku_erp    VARCHAR(50)
    ,precio_obj VARCHAR(MAX)
);

DECLARE @conexion   VARCHAR(200)
        ,@bd        VARCHAR(100)

SELECT TOP 1 
    @conexion   =   cadena_conexion
    ,@bd        =   base_datos 
FROM conexiones
WHERE Id = 2

DELETE @final

/*
DECLARE @t126_mc_items_precios TABLE(
    f126_fecha_activacion   DATETIME
    ,f126_rowid_item        VARCHAR(10)
    ,f126_rowid_item_ext    VARCHAR(10)
    ,f126_precio            DECIMAL(18, 2)
);

INSERT INTO @t126_mc_items_precios(f126_fecha_activacion, f126_rowid_item, f126_rowid_item_ext, f126_precio)
EXEC('
    SELECT
        f126_fecha_activacion,
        f126_rowid_item,
        f126_rowid_item_ext,
        f126_precio
    FROM OPENROWSET(
        ''SQLNCLI'',
        ''' + @conexion + ''',
        ''
            SELECT
                f126_fecha_activacion,
                f126_rowid_item,
                f126_rowid_item_ext,
                f126_precio
            FROM (
                SELECT
                    f126_fecha_activacion,
                    f126_rowid_item,
                    f126_rowid_item_ext,
                    f126_precio
                    ,ROW_NUMBER() OVER (PARTITION BY f126_rowid_item_ext ORDER BY f126_fecha_activacion DESC) AS rn
                FROM ' + @bd + '.dbo.t126_mc_items_precios
                WHERE
                f126_id_lista_precio = ''''' + @IdListaPrecio + '''''
                AND
                f126_id_cia = ' + @IdCia + '
            ) AS subquery
            WHERE rn = 1
        ''
    )
')
*/

DECLARE @PreciosPorExtension TABLE(
    f121_id_barras_principal VARCHAR(50)
    ,f126_precio            DECIMAL(18, 2)
);

INSERT INTO @PreciosPorExtension
EXEC('
    SELECT
        f121_id_barras_principal,
        f126_precio
    FROM OPENROWSET(
        ''SQLNCLI'',
        ''' + @conexion + ''',
        ''
            SELECT DISTINCT
                f121_id_barras_principal,
                f126_precio
            FROM (
                SELECT
                    f121_id_barras_principal,
                    f126_precio
                    ,ROW_NUMBER() OVER (PARTITION BY f126_rowid_item_ext ORDER BY f126_fecha_activacion DESC) AS rn
                FROM ' + @bd + '.dbo.t126_mc_items_precios
                INNER JOIN ' + @bd + '.dbo.t121_mc_items_extensiones AS t121
                    ON 
                    f126_rowid_item_ext = t121.f121_rowid
                    OR
                    f126_rowid_item = t121.f121_rowid_item
                WHERE
                f126_id_lista_precio = ''''' + @IdListaPrecio + '''''
                AND
                f126_id_cia = ' + @IdCia + '
                AND
                f121_id_cia = ' + @IdCia + '
                AND
                f121_id_barras_principal IS NOT NULL
            ) AS subquery
            WHERE rn = 1
        ''
    )
')

/*
DECLARE @t121_mc_items_extensiones TABLE(
    f121_rowid            VARCHAR(10)
    ,f121_rowid_item      VARCHAR(10)
    ,f121_id_barras_principal VARCHAR(50)
);

INSERT INTO @t121_mc_items_extensiones(f121_rowid, f121_rowid_item, f121_id_barras_principal)
EXEC('
    SELECT
        f121_rowid
        ,f121_rowid_item
        ,f121_id_barras_principal 
    FROM OPENROWSET(
        ''SQLNCLI''
        , '''+@conexion+'''
        , ''
            SELECT
                f121_rowid
                ,f121_rowid_item
                ,f121_id_barras_principal
            FROM ' + @bd + '.dbo.t121_mc_items_extensiones
            WHERE
                f121_id_cia = ' + @IdCia + '
        ''
    )
')
*/

/*  Habilitar si se van a clasificar productos por planes y criterios   */

/* 
DECLARE @t125_mc_items_criterios TABLE (
    f125_id_plan                NVARCHAR(3)
    ,f125_id_criterio_mayor     NVARCHAR(4)
    ,f125_rowid_item            VARCHAR(10)
);

INSERT INTO @t125_mc_items_criterios (f125_id_plan, f125_id_criterio_mayor, f125_rowid_item)
EXEC('
	SELECT DISTINCT
		f125_id_plan
		,f125_id_criterio_mayor
		,f125_rowid_item
	FROM OPENROWSET(
		''sqlncli''
 		,''' + @conexion + '''
 		,
		''
			SELECT DISTINCT
				f125_id_plan
				,f125_id_criterio_mayor
				,f125_rowid_item
			FROM	' + @bd + '.dbo.t125_mc_items_criterios
			WHERE
				f125_id_plan    =   ''''' + @IdPlan + '''''  
    			AND
				f125_id_criterio_mayor  =   ' + @IdCriterioMayor + '
                AND
                f125_id_cia = ' + @IdCia + '
		''
	)
')
*/


INSERT INTO @final(id_variante,sku_erp,precio_obj)
SELECT  
    v.id_variante,
    sku_erp,
    [precio_obj] = (
        SELECT 
            [variant] = (
                SELECT 
                    v.id_variante AS id,
                    f126_precio AS compare_at_price
                FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
            )
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    )
FROM variantes AS v
INNER JOIN @PreciosPorExtension
    ON LTRIM(RTRIM(f121_id_barras_principal)) = LTRIM(RTRIM(sku_erp))
/*
INNER JOIN @t125_mc_items_criterios AS t125
    ON t125.f125_rowid_item = t121.f121_rowid_item  /*  Habilitar si se van a clasificar productos por planes y criterios   */
*/

--Realizar el MERGE
MERGE INTO dbo.precios AS TARGET
USING (
    SELECT 
        id_variante,
        sku_erp,
        precio_obj
    FROM @final
) AS source
ON target.id_variante = source.id_variante
WHEN MATCHED AND target.precio_obj <> source.precio_obj 
    THEN
        UPDATE SET
            target.precio_obj = source.precio_obj,
            target.sincronizado = 0,
            target.fecha_sincronizacion = NULL
WHEN NOT MATCHED BY TARGET
    THEN
        INSERT (id_variante, sku_erp, precio_obj, sincronizado, fecha_sincronizacion)
        VALUES (source.id_variante, source.sku_erp, source.precio_obj, 0, NULL);