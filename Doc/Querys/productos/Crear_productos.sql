/** THERMOS - CREACIÓN DE PRODUCTOS EN SHOPIFY DESDE SIESA **/
DECLARE @thm_t117_productos TABLE   (
    f117_descripcion    NVARCHAR(255)
    ,f117_id            VARCHAR(255)
    ,f117_id_cia        VARCHAR(2)
);

DECLARE @thm_t119_productos TABLE   (
    f119_descripcion    NVARCHAR(255)
    ,f119_id            VARCHAR(255)
    ,f119_id_cia        VARCHAR(2)
);

DECLARE @thm_t120_productos TABLE   (
    f120_rowid          VARCHAR(10)
    ,f120_descripcion   NVARCHAR(255)
);

DECLARE @thm_t121_productos TABLE   (
    f121_rowid                  VARCHAR(10)
    ,f121_rowid_item            VARCHAR(10)
    ,f121_id_ext1_detalle       VARCHAR(50)
    ,f121_id_ext2_detalle       VARCHAR(50)
    ,f121_id_cia                VARCHAR(2)
    ,f121_id_barras_principal   NVARCHAR(50)
);

DECLARE @thm_t125_productos TABLE (
    f125_id_plan                NVARCHAR(3)
    ,f125_id_criterio_mayor     NVARCHAR(4)
    ,f125_rowid_item            VARCHAR(10)
);

DECLARE @thm_t126_productos TABLE (
    f126_rowid_item                 VARCHAR(10)
    ,f126_rowid_item_ext            VARCHAR(10)
    ,f126_precio                    DECIMAL(18, 2)
    ,f126_fecha_ts_actualizacion    DATETIME
);

DECLARE	@conexion	            VARCHAR(200)
		,@bd		            VARCHAR(100)

DECLARE	@productVendor			NVARCHAR(10)	=	'Thermos'
DECLARE	@productDefaultStatus	NVARCHAR(10)	=	'draft'
DECLARE @IdPlan                 VARCHAR(3)  	=   '010'
DECLARE @FechaInicio            DATETIME    	=   '2025-02-25'
DECLARE @IdListaPrecio         	VARCHAR(3) 		=   '001'
DECLARE @TipoExtension1         VARCHAR(5)  	=   'Color'
DECLARE @TipoExtension2         VARCHAR(5)  	=   'Talla'
DECLARE @IdCriterioMayor        VARCHAR(4)		=   '0001'
DECLARE @InventoryManagement    NVARCHAR(10)	=	'shopify'
 
SELECT TOP 1 
	@conexion   =   cadena_conexion
	,@bd        =   base_datos 
FROM conexiones

/*	t117	-	Extensiones Detalle 1	*/

INSERT INTO @thm_t117_productos (f117_descripcion, f117_id, f117_id_cia)
EXEC('
	SELECT
		TRIM(f117_descripcion)	AS	f117_descripcion
		,f117_id
		,f117_id_cia
	FROM OPENROWSET(
		''sqlncli''
 		,''' + @conexion + '''
 		,
		''
			SELECT
				f117_descripcion
				,f117_id
				,f117_id_cia
			FROM '+ @bd + '.dbo.t117_mc_extensiones1_detalle
			WHERE
				f117_descripcion	IS NOT NULL
				OR
				f117_descripcion	<>	''''''''
				OR	
				f117_descripcion	!=	''''NO APLICA''''
		''
	)
')


/*	t119	-	Extensiones Detalle 2	*/

INSERT INTO @thm_t119_productos (f119_descripcion, f119_id, f119_id_cia)
EXEC('
	SELECT
		TRIM(f119_descripcion)	AS	f119_descripcion
		,f119_id
		,f119_id_cia
	FROM OPENROWSET(
		''sqlncli''
 		,''' + @conexion + '''
 		,
		''
			SELECT
				f119_descripcion
				,f119_id
				,f119_id_cia
			FROM '+ @bd + '.dbo.t119_mc_extensiones2_detalle
			WHERE
				f119_descripcion	IS NOT NULL
				OR
				f119_descripcion	<>	''''''''
				OR	
				f119_descripcion	!=	''''NO APLICA''''
		''
	)
')


/*	t120	-	Items	*/

INSERT INTO @thm_t120_productos (f120_rowid, f120_descripcion)
EXEC('
	SELECT
		f120_rowid
		,f120_descripcion
	FROM	OPENROWSET(
		''sqlncli''
 		,''' + @conexion + '''
 		,
		''
			SELECT DISTINCT
				f120_rowid
				,f120_descripcion
			FROM	' + @bd + '.dbo.t120_mc_items
			WHERE
				f120_ts > ''''' + @FechaInicio + '''''
		''
	)
')

/*	t121	-	Item extensiones	*/

INSERT INTO @thm_t121_productos (f121_rowid, f121_rowid_item, f121_id_ext1_detalle, f121_id_ext2_detalle, f121_id_cia, f121_id_barras_principal)
EXEC('
	SELECT DISTINCT
		f121_rowid
		,f121_rowid_item
		,f121_id_ext1_detalle
		,f121_id_ext2_detalle
		,f121_id_cia
		,f121_id_barras_principal
	FROM OPENROWSET(
		''sqlncli''
 		,''' + @conexion + '''
 		,
		''
			SELECT DISTINCT
				f121_rowid
				,f121_rowid_item
				,f121_id_ext1_detalle
				,f121_id_ext2_detalle
				,f121_id_cia
				,f121_id_barras_principal
			FROM	' + @bd + '.dbo.t121_mc_items_extensiones
            WHERE
                (
                    f121_fecha_actualizacion    >   ''''' + @FechaInicio + '''''
                    OR
                    f121_fecha_creacion         >   ''''' + @FechaInicio + '''''
                )
                AND
                (
                    f121_id_barras_principal IS NOT NULL
                    AND
                    TRIM(f121_id_barras_principal) <> ''''''''
                )
		''
	)
')

/*	t125	-	Items Criterios	*/

INSERT INTO @thm_t125_productos (f125_id_plan, f125_id_criterio_mayor, f125_rowid_item)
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
		''
	)
')

/*	t126	-	Lista de precios	*/

INSERT INTO @thm_t126_productos (f126_rowid_item, f126_rowid_item_ext, f126_precio, f126_fecha_ts_actualizacion)
EXEC('
	SELECT DISTINCT
		f126_rowid_item
        ,f126_rowid_item_ext
		,f126_precio
		,f126_fecha_ts_actualizacion
	FROM OPENROWSET(
		''sqlncli''
 		,''' + @conexion + '''
 		,
		''
			SELECT DISTINCT
				f126_rowid_item
                ,f126_rowid_item_ext
				,f126_precio
				,f126_fecha_ts_actualizacion
			FROM	' + @bd + '.dbo.t126_mc_items_precios
			WHERE
				f126_id_lista_precio    =   ''''' + @IdListaPrecio + '''''
		''
	)
')

SELECT
    JSON_QUERY((
        SELECT
            t120.f120_descripcion		AS	[product.title],
            t120.f120_descripcion		AS	[product.body_html],
            @productVendor				AS	[product.vendor],
            SUBSTRING(
                f120_descripcion,
                1,
                CHARINDEX(' ', f120_descripcion + ' ') - 1
            )						AS	[product.producttype],
            @productDefaultStatus		AS	[product.status],
            (
                SELECT DISTINCT
                    CASE
                        WHEN TRIM(f119_descripcion) != 'NO APLICA' THEN TRIM(f119_descripcion)
                        ELSE ''
                    END											AS	[option1],
                    CASE
                        WHEN TRIM(f117_descripcion) != 'NO APLICA' THEN TRIM(f117_descripcion)
                        ELSE ''
                    END											AS	[option2],
                    (
                        SELECT 
                            f126_precio
                        FROM @thm_t126_productos
                        WHERE 
                            (   
                                f126_rowid_item =   f120_rowid
                                OR
                                f126_rowid_item_ext = f121_rowid
                            )
                            AND 
                            f126_fecha_ts_actualizacion = (
                                SELECT MAX(f126_fecha_ts_actualizacion)
                                FROM @thm_t126_productos
                                WHERE 
                                f126_rowid_item =   f120_rowid
                                OR
                                f126_rowid_item_ext = f121_rowid
                            )
                    )											AS	[price],
                    t121_variantes.f121_id_barras_principal	AS	[sku],
                    t121_variantes.f121_id_barras_principal	AS	[barcode],
                    @InventoryManagement            AS	[inventory_management]
                FROM @thm_t121_productos	AS	t121_variantes
                    INNER JOIN	@thm_t119_productos	AS	t119	ON
                        t119.f119_id	=	t121_variantes.f121_id_ext2_detalle
                        AND
                        t119.f119_id_cia	=	t121_variantes.f121_id_cia
                    INNER JOIN	@thm_t117_productos	AS	t117	ON 
                        t117.f117_id	=	t121_variantes.f121_id_ext1_detalle
                        AND
                        t117.f117_id_cia	=	t121_variantes.f121_id_cia
                    LEFT JOIN @thm_t126_productos	AS	t126		ON
                        (
                            t126.f126_rowid_item	=	t120.f120_rowid
                            OR
                            t126.f126_rowid_item_ext = t121_variantes.f121_rowid
                        )
                    LEFT JOIN variantes	AS	v	ON
                        v.sku_erp = t121_variantes.f121_id_barras_principal
                WHERE
                    f121_rowid_item	=	f120_rowid
                    AND
                    v.sku_erp	IS NULL
                FOR JSON PATH
            )	AS	[product.variants],
            (
                SELECT
                    [name],
                    JSON_QUERY('[' + STRING_AGG('"' + [value] + '"', ',') + ']') AS [values]
                FROM (
                    SELECT DISTINCT
                        @TipoExtension1				AS	[name],
                        f119_descripcion			AS	[value]
                    FROM @thm_t121_productos	AS	t121_ext1
                        INNER JOIN @thm_t119_productos	ON 
                            f119_id = f121_id_ext2_detalle 
                            AND 
                            f119_id_cia = f121_id_cia
                        LEFT JOIN variantes	AS	v	ON
                            v.sku_erp = t121_ext1.f121_id_barras_principal
                    WHERE 
                        f121_rowid_item = f120_rowid 
                        AND
                        v.sku_erp IS NULL
                        AND (
                            TRIM(f119_descripcion) IS NOT NULL 
                            OR 
                            TRIM(f119_descripcion) <> '' 
                            OR 
                            TRIM(f119_descripcion) != 'NO APLICA'
                        )
                    UNION ALL
                    SELECT DISTINCT 
                        @TipoExtension2				AS	[name],
                        f117_descripcion			AS	[value]
                    FROM @thm_t121_productos	AS	t121_ext2
                        INNER JOIN @thm_t117_productos	ON 
                            f117_id = f121_id_ext1_detalle 
                            AND 
                            f117_id_cia = f121_id_cia
                        LEFT JOIN variantes	AS	v	ON
                            v.sku_erp = t121_ext2.f121_id_barras_principal
                    WHERE 
                        f121_rowid_item = f120_rowid 
                        AND
                        v.sku_erp IS NULL
                        AND 
                        (
                            TRIM(f117_descripcion) IS NOT NULL 
                            AND 
                            TRIM(f117_descripcion) <> '' 
                            AND 
                            TRIM(f117_descripcion) != 'NO APLICA'
                        )
                ) AS options_union
                GROUP BY [name]
                FOR JSON PATH
            )	AS	[product.options]
        FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
    )) AS ProductJSON
FROM @thm_t120_productos AS t120
WHERE
    EXISTS (
		SELECT *
        FROM @thm_t121_productos	AS	t121_variantes
            INNER JOIN	@thm_t119_productos	AS	t119	ON
                t119.f119_id	=	t121_variantes.f121_id_ext2_detalle
                AND
                t119.f119_id_cia	=	t121_variantes.f121_id_cia
            INNER JOIN	@thm_t117_productos	AS	t117	ON 
                t117.f117_id	=	t121_variantes.f121_id_ext1_detalle
                AND
                t117.f117_id_cia	=	t121_variantes.f121_id_cia
            LEFT JOIN @thm_t126_productos	AS	t126		ON
                t126.f126_rowid_item	=	t120.f120_rowid
                OR
                t126.f126_rowid_item_ext = t121_variantes.f121_rowid
            LEFT JOIN variantes	AS	v	ON
                v.sku_erp = t121_variantes.f121_id_barras_principal
		WHERE
            f121_rowid_item	=	f120_rowid
            AND
            v.sku_erp	IS NULL
    )
    AND 
	EXISTS (
        SELECT DISTINCT
			@TipoExtension1				AS	[name],
            f119_descripcion			AS	[value]
            FROM @thm_t121_productos	AS	t121_ext1
                INNER JOIN @thm_t119_productos	ON 
                    f119_id = f121_id_ext2_detalle 
                    AND 
                    f119_id_cia = f121_id_cia
                LEFT JOIN variantes	AS	v	ON
                    v.sku_erp = t121_ext1.f121_id_barras_principal
            WHERE 
                f121_rowid_item = f120_rowid 
                AND
                v.sku_erp IS NULL
                AND (
                    TRIM(f119_descripcion) IS NOT NULL 
                    OR 
                    TRIM(f119_descripcion) <> '' 
                    OR 
                    TRIM(f119_descripcion) != 'NO APLICA'
                )
                UNION ALL
                SELECT DISTINCT 
                    @TipoExtension2				AS	[name],
                    f117_descripcion			AS	[value]
                FROM @thm_t121_productos	AS	t121_ext2
                    INNER JOIN @thm_t117_productos	ON 
                        f117_id = f121_id_ext1_detalle 
                        AND 
                        f117_id_cia = f121_id_cia
                    LEFT JOIN variantes	AS	v	ON
                        v.sku_erp = t121_ext2.f121_id_barras_principal
                WHERE 
                    f121_rowid_item = f120_rowid 
                    AND
                    v.sku_erp IS NULL
                    AND 
                    (
                        TRIM(f117_descripcion) IS NOT NULL 
                        AND 
                        TRIM(f117_descripcion) <> '' 
                        AND 
                        TRIM(f117_descripcion) != 'NO APLICA'
                    )
    )
    AND
    EXISTS (
        SELECT * 
        FROM @thm_t125_productos AS t125
        WHERE t125.f125_rowid_item = f120_rowid
    );