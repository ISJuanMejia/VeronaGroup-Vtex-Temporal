/** THERMOS - CREACIÓN DE PRODUCTOS EN SHOPIFY DESDE SIESA **/
IF OBJECT_ID('tempdb..##thm_products')  IS NOT NULL DROP TABLE ##thm_products;
 
DECLARE	@productVendor			NVARCHAR(MAX)	=	'Thermos'
DECLARE	@productDefaultStatus	NVARCHAR(MAX)	=	'draft'
DECLARE	@conexion	            VARCHAR(200)
		,@bd		            VARCHAR(100)
 
SELECT TOP 1 
	@conexion   =   cadena_conexion
	,@bd        =   base_datos 
FROM conexiones
WHERE id = 2
 
EXEC('
	SELECT *
	INTO ##thm_products
	FROM OPENROWSET(
		''sqlncli''
		,''' + @conexion + '''
		,''
		SELECT
			f120_descripcion					AS	[product.title]
			,f120_descripcion					AS	[product.body_html]
			,''''' + @productVendor + '''''		AS	[product.vendor]
			,SUBSTRING(
				f120_descripcion
				, 1
				, CHARINDEX(
					'''' ''''
					,f120_descripcion + '''' ''''
				) - 1
			)										AS	[product.producttype]
			,''''' + @productDefaultStatus + '''''	AS	[product.status]
			,(
				SELECT DISTINCT
					CASE	
						WHEN f117_descripcion != ''''NO APLICA'''' THEN f117_descripcion
						ELSE ''''''''
					END								AS	[option1]
					,CASE
						WHEN f119_descripcion != ''''NO APLICA'''' THEN f119_descripcion
						ELSE ''''''''
					END								AS	[option2]
					,f126_precio					AS	[price]
					,f121_id_barras_principal		AS	[sku]
					,f121_id_barras_principal		AS	[barcode]
				FROM ' + @bd + '.dbo.t121_mc_items_extensiones
				    INNER JOIN ' + @bd + '.dbo.t117_mc_extensiones1_detalle ON f117_id = f121_id_ext1_detalle AND f117_id_cia = f121_id_cia
				    INNER JOIN ' + @bd + '.dbo.t119_mc_extensiones2_detalle ON f119_id = f121_id_ext2_detalle AND f119_id_cia = f121_id_cia
				    INNER JOIN ' + @bd + '.dbo.t126_mc_items_precios		ON --f126_rowid_item = f120_rowid
                    														--AND
                                                                            f126_rowid_item_ext = f121_rowid
				WHERE f121_rowid_item = f120_rowid
				FOR JSON PATH
			)										AS	[product.variants]
			,(
				SELECT
					[name]
					,JSON_QUERY(''''['''' + STRING_AGG(''''"'''' + [value] + ''''"'''', '''','''') + '''']'''')	AS	[values]
				FROM (
					SELECT DISTINCT
						''''Color''''				AS	[name]
						,f117_descripcion			AS	[value]
					FROM ' + @bd + '.dbo.t121_mc_items_extensiones
					INNER JOIN ' + @bd + '.dbo.t117_mc_extensiones1_detalle	ON f117_id = f121_id_ext1_detalle AND f117_id_cia = f121_id_cia
					WHERE f121_rowid_item = f120_rowid AND (f117_descripcion IS NOT NULL OR f117_descripcion <> '''''''' OR f117_descripcion != ''''NO APLICA'''')
					UNION ALL
					SELECT DISTINCT 
						''''Talla''''				AS	[name]
						,f119_descripcion			AS	[value]
					FROM ' + @bd + '.dbo.t121_mc_items_extensiones
					INNER JOIN ' + @bd + '.dbo.t119_mc_extensiones2_detalle	ON f119_id = f121_id_ext2_detalle AND f119_id_cia = f121_id_cia
					WHERE f121_rowid_item = f120_rowid and (f119_descripcion IS NOT NULL AND f119_descripcion <> '''''''' AND f119_descripcion != ''''NO APLICA'''')
				) AS options_union
				GROUP BY [name]
				FOR JSON PATH
			)										AS	[product.options]
		FROM ' + @bd + '.dbo.t120_mc_items
		''
	)
')
 
SELECT * FROM ##thm_products

IF OBJECT_ID('tempdb..##thm_products')  IS NOT NULL DROP TABLE ##thm_products;