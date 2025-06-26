DECLARE
	@productos_sin_codigos_barras_shopify	BIT	=	0
	,@productos_en_shopify_y_no_en_erp		BIT	=	0
	,@productos_en_erp_y_no_en_shopify		BIT	=	0
	,@productos_sin_codigos_barras_erp		BIT	=	0
	,@productos_en_erp_y_shopify			BIT	=	0
	,@inventarios_sin_sincronizar			BIT	=	0
	,@inventarios_relacionados_en_erp		BIT	=	0
	,@productos_por_orden 					BIT	=	1
	,@estados_ordenes						BIT	=	0
	,@mostrar_ordenes						BIT	=	0

/*
    Si está en pruebas colocar 1, sino 0
*/
DECLARE @testing    INT =   0;
	
/*	Conexión	*/
DECLARE	
	@conexion	VARCHAR(200)
	,@bd		VARCHAR(100)

SELECT TOP 1 
	@conexion   =   cadena_conexion
	,@bd        =   base_datos 
FROM conexiones
WHERE
    id  = 
        CASE
            WHEN @testing   =   1
            	THEN    1
        	WHEN @testing   =   0
            	THEN    2
        END

DECLARE @erp_products TABLE(
	f120_id						VARCHAR(50)
	,f120_descripcion			VARCHAR(50)
	,f121_id_barras_principal	VARCHAR(20)
	,f121_ind_estado			INT
	,f121_id_ext1_detalle		VARCHAR(20)
	,f121_id_ext2_detalle		VARCHAR(20)
	,f117_descripcion			VARCHAR(MAX)
	,f119_descripcion			VARCHAR(MAX)
)

IF (
	@productos_sin_codigos_barras_shopify = 1
	OR
	@productos_en_shopify_y_no_en_erp = 1
	OR
	@productos_en_erp_y_no_en_shopify = 1
	OR
	@productos_sin_codigos_barras_erp = 1
	OR
	@productos_en_erp_y_shopify = 1
	OR
	@productos_por_orden = 1
)
BEGIN
	INSERT INTO @erp_products
	EXEC('
		SELECT DISTINCT
			f120_id
			,f120_descripcion
			,f121_id_barras_principal
			,f121_ind_estado
			,f121_id_ext1_detalle
			,f121_id_ext2_detalle
			,f117_descripcion
			,f119_descripcion
		FROM OPENROWSET(
			''SQLNCLI''
			, ''' + @conexion + '''
			, ''
				SELECT 
					f120_id
					,f120_descripcion
					,f121_id_barras_principal
					,f121_ind_estado
					,f121_id_ext1_detalle
					,f121_id_ext2_detalle
					,f117_descripcion
					,f119_descripcion
				FROM ' + @bd + '.dbo.t121_mc_items_extensiones
				INNER JOIN ' + @bd + '.dbo.t120_mc_items ON f121_rowid_item = f120_rowid
				INNER JOIN ' + @bd + '.dbo.t117_mc_extensiones1_detalle ON f117_id = [f121_id_ext1_detalle]
				INNER JOIN ' + @bd + '.dbo.t119_mc_extensiones2_detalle ON f119_id = [f121_id_ext2_detalle]
			''
		)'
	)
END

IF (@productos_sin_codigos_barras_shopify = 1)
BEGIN
	/* --* Productos sin Código de barras en Shopify */
	SELECT
		p.id_producto
		,id_variante
		,sku_erp									AS	Codigo_barras_shopify
		,JSON_VALUE(p.producto_obj, '$.title')		AS	nombre_producto_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')	AS	Talla_Shopify
		,JSON_VALUE(v.variante_obj, '$.option2')	AS	Color_Shopify
		,erp.f120_descripcion						AS	nombre_producto_erp
		,erp.f121_id_ext1_detalle					AS	extension_1_erp
		,erp.f121_id_ext2_detalle					AS	extension_2_erp
		,JSON_VALUE(producto_obj, '$.status')		AS	estado_shopify
	FROM productos AS P
	INNER JOIN variantes AS v ON v.id_producto = p.id_producto
	LEFT JOIN @erp_products erp ON f121_id_barras_principal = sku_erp
	WHERE
		JSON_VALUE(producto_obj, '$.status') != 'draft'
		AND
		(
			sku_erp IS NULL
			OR
			sku_erp = ''
		)
END

IF (@productos_en_shopify_y_no_en_erp = 1)
BEGIN
	/* --* Productos en Shopify y no en ERP*/
	SELECT 
		p.id_producto
		,id_variante
		,sku_erp									AS	Codigo_barras_shopify
		,JSON_VALUE(p.producto_obj, '$.title')		AS	nombre_producto_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')	AS	Talla_Shopify
		,JSON_VALUE(v.variante_obj, '$.option2')	AS	Color_Shopify
		,erp.f120_descripcion						AS	nombre_producto_erp
		,erp.f121_id_ext1_detalle					AS	extension_1_erp
		,erp.f121_id_ext2_detalle					AS	extension_2_erp
		,JSON_VALUE(producto_obj, '$.status')		AS	estado_shopify
	FROM productos	AS p
	INNER JOIN variantes v ON v.id_producto = p.id_producto
	LEFT JOIN @erp_products erp ON f121_id_barras_principal = sku_erp
	WHERE
		JSON_VALUE(producto_obj, '$.status') != 'draft'
		AND
		(
			f121_id_barras_principal IS NULL
			AND
			sku_erp IS NOT NULL
			AND
			sku_erp != ''
		)
END

IF (@productos_en_erp_y_no_en_shopify = 1)
BEGIN
	SELECT 
		p.id_producto
		,id_variante
		,erp.f121_id_barras_principal				AS	Codigo_barras_erp
		,JSON_VALUE(p.producto_obj, '$.title')		AS	nombre_producto_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')	AS	Talla_Shopify
		,JSON_VALUE(v.variante_obj, '$.option2')	AS	Color_Shopify
		,erp.f120_descripcion						AS	nombre_producto_erp
		,erp.f121_id_ext1_detalle					AS	extension_1_erp
		,erp.f121_id_ext2_detalle					AS	extension_2_erp
		,erp.f121_ind_estado						AS	estado_erp
	FROM @erp_products erp
	LEFT JOIN variantes v ON f121_id_barras_principal = sku_erp
	LEFT JOIN productos P ON f121_id_barras_principal = sku_erp
	WHERE f121_id_barras_principal IS NOT NULL AND (sku_erp IS NULL OR sku_erp = '')
END

IF (@productos_sin_codigos_barras_erp = 1)
BEGIN
	SELECT 
		p.id_producto
		,id_variante
		,erp.f121_id_barras_principal				AS	Codigo_barras_erp
		,JSON_VALUE(p.producto_obj, '$.title')		AS	nombre_producto_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')	AS	Talla_Shopify
		,JSON_VALUE(v.variante_obj, '$.option2')	AS	Color_Shopify
		,erp.f120_descripcion						AS	nombre_producto_erp
		,erp.f121_id_ext1_detalle					AS	extension_1_erp
		,erp.f121_id_ext2_detalle					AS	extension_2_erp
		,erp.f121_ind_estado						AS	estado_erp
	FROM @erp_products erp
	LEFT JOIN variantes v ON f121_id_barras_principal = sku_erp
	LEFT JOIN productos P ON f121_id_barras_principal = sku_erp
	WHERE f121_id_barras_principal IS NULL
END

IF (@productos_en_erp_y_shopify = 1)
BEGIN
	SELECT 
		p.id_producto
		,id_variante
		,erp.f121_id_barras_principal				AS	Codigo_barras_erp
		,JSON_VALUE(p.producto_obj, '$.title')		AS	nombre_producto_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')	AS	Talla_Shopify
		,JSON_VALUE(v.variante_obj, '$.option2')	AS	Color_Shopify
		,erp.f120_descripcion						AS	nombre_producto_erp
		,erp.f121_id_ext1_detalle					AS	extension_1_erp
		,erp.f121_id_ext2_detalle					AS	extension_2_erp
		,JSON_VALUE(producto_obj, '$.status')		AS	estado_shopify
		,erp.f121_ind_estado						AS	estado_erp
	FROM productos	AS p
	INNER JOIN variantes v ON v.id_producto = p.id_producto
	INNER JOIN @erp_products erp ON f121_id_barras_principal = sku_erp
	-- WHERE
	-- 	JSON_VALUE(producto_obj, '$.status') != 'draft'
END

IF (@inventarios_sin_sincronizar = 1)
BEGIN
	SELECT
		i.id
		,i.id_variante
		,p.id_producto
		,i.sku_erp
		,JSON_VALUE(i.inventario_obj, '$.available')	AS	cantidad
		,JSON_VALUE(p.producto_obj, '$.title')			AS	nombre_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')		AS	option_1_shopify
		,JSON_VALUE(v.variante_obj, '$.option2')		AS	option_2_shopify
		,i.sincronizado
		,i.fecha_sincronizacion
	FROM INVENTARIOS I
	INNER JOIN VARIANTES V ON I.id_variante = V.id_variante
	INNER JOIN productos p ON p.id_producto = v.id_producto
	LEFT JOIN @erp_products erp ON f121_id_barras_principal = v.sku_erp
	WHERE I.sincronizado = 0
	ORDER BY i.id
END

IF (@inventarios_relacionados_en_erp = 1)
BEGIN
	SELECT 
		f120_descripcion							AS	nombre_erp
		,f117_descripcion							AS	extension_1_erp
		,f119_descripcion							AS	extension_2_erp
		,JSON_VALUE(p.producto_obj, '$.title')		AS	nombre_shopify
		,JSON_VALUE(v.variante_obj, '$.option1')	AS	option_1_shopify
		,JSON_VALUE(v.variante_obj, '$.option2')	AS	option_2_shopify
		,v.sku_erp									AS	codigo_barras
		,v.variante_obj
		,i.id_variante
		,i.sku_erp
	FROM	variantes	AS	v
	INNER	JOIN productos		AS	p	ON	p.id_producto				=	v.id_producto
	INNER	JOIN inventarios	AS	i	ON	i.id_variante				=	v.id_variante
	LEFT	JOIN @erp_products	AS	erp	ON	f121_id_barras_principal	=	v.sku_erp
	WHERE
		f121_id_barras_principal IS NOT NULL
		AND
		JSON_VALUE(p.producto_obj, '$.status') = 'active'
		AND
		i.sincronizado = 0
END

IF (@productos_por_orden = 1)
BEGIN
	SELECT 
	(
		SELECT 
			id_orden
			,JSON_VALUE(LI.value, '$.variant_id') as variant_id
			,sku_erp
			,JSON_VALUE(LI.value, '$.name') as name
			,erp.f121_id_barras_principal
			,erp.f120_descripcion
			, erp.f121_id_ext1_detalle
			, erp.f121_id_ext2_detalle
		FROM OPENJSON(orden_obj, '$.line_items')	AS LI
		LEFT JOIN variantes v ON v.id_variante = JSON_VALUE(LI.value, '$.variant_id')
		LEFT JOIN @erp_products erp ON f121_id_barras_principal = sku_erp
		ORDER BY id_orden
		FOR JSON PATH
	) AS ORDERS
	FROM ordenes 
	WHERE
		id_orden IN (
    		'FV86631'--, 'FV86452', 'FV86376'
		)
	FOR JSON PATH
END

IF (@estados_ordenes = 1)
BEGIN
	SELECT TOP (1000) COUNT(*)
	FROM [integracion-OneHalf-Shopify].[dbo].[ordenes]
	WHERE fecha_creacion >= '2025-04-30 16:22:00'

	SELECT TOP (1000) COUNT(*)
	FROM [integracion-OneHalf-Shopify].[dbo].[ordenes]
	WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 1
	---0
	SELECT TOP (1000) COUNT(*)
	FROM [integracion-OneHalf-Shopify].[dbo].[ordenes]
	WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 2
	---3
	SELECT TOP (1000) COUNT(*)
	FROM [integracion-OneHalf-Shopify].[dbo].[ordenes]
	WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 3
	---23
	SELECT TOP (1000) COUNT(*)
	FROM [integracion-OneHalf-Shopify].[dbo].[ordenes]
	WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado >= 4
	---659
END

IF (@mostrar_ordenes = 1)
BEGIN
	SELECT TOP 25 * FROM ordenes WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 1 ORDER BY ID_ORDEN DESC
	SELECT TOP 25 * FROM ordenes WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 2 ORDER BY ID_ORDEN DESC
	SELECT TOP 25 * FROM ordenes WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 3 ORDER BY ID_ORDEN DESC
	SELECT TOP 25 * FROM ordenes WHERE fecha_creacion >= '2025-04-30 16:22:00' AND id_estado = 4 ORDER BY ID_ORDEN DESC
END

/*
UPDATE ORDENES SET INTENTOS = 0 
WHERE 
    id_orden = 'FV85439'
    AND
    intentos != 0
    AND
    fecha_creacion >= '2025-05-04 00:00:00' 
    AND 
    fecha_creacion <= '2025-04-30 16:22:00'
    AND 
    id_estado = 3
*/

/*
SELECT TOP (1000) [id]
    ,[id_variante]
    ,[sku_erp]
    ,JSON_VALUE([inventario_obj], '$.available')    CANTIDAD
    ,[sincronizado]
    ,[fecha_sincronizacion]
FROM [integracion-OneHalf-Shopify].[dbo].[inventarios]
WHERE
	sku_erp IN (
		'7709331922182','7709331922113','7709331922137','7709674536947','7709869679930','7709331922175','7709876030434','7709943088221','7709943088245'
		,'7709943088269','7709943088238','7709943088283','7709943088276','7708932445892','7709844673601','7709844673649','7709657780923','7709657780930'
		,'7709844673625','7709974453708','7709974453760','7709974453722','7709974453784','7709852727921','7708914128331','7709582477691','7709582477615'
		,'7709582477684','7709558281000','7709558281079','7709558281017','7709558281086','7709558281031','7709558281055','7709883567466','7709883567411'
		,'7708961038980','7709558281062','7709559417620','7709059511163','7709059511149','7709059511194','7709331922151','7709331922120','7709076863603'
		,'7709076863610','7709076863672','7709076863641','7709076863689','7709076863696','7709076863665','7709076863634','7709076863658','7709076863627'
		,'7709844673632','7709844673670','7709844673656','7709883567435','7709059511187','7708988646366','7708988646380','7708988646311','7708988646359'
		,'7708988646328','7708961038973','7708961038966','7708961038959','7708961038904','7708961038942','7708961038911','7708954212854','7708954212809'
		,'7708954212878','7708954212816','7708954212830','7708954212861','7708954212823','7708954212847','7708954212892','7709559417613','7709559417651'
		,'7708961038935','7709049095987','7709049095963','7709049095956','7709049095970','7709429257097','7709429257042','7709429257028','7709429257073'
		,'7709429257004','7709196350380','7709842559402','7709842559433','7709842559419','7709842559471','7709842559495','7709842559440','7709842559488'
		,'7709842559457','7709842559426','7709429257035','7709429257059','7709429257011','7709429257080','7709429257066','7709196350397','7709196350311'
		,'7709196350366','7709844673663','7709049095994','7709049095918','7709049095932','7709049095949','7709196350359','7709196350335','7709196350373'
		,'7709196350304','7709664889343','7709664889374','7709664889312','7709368174134','7709368174189','7709368174172','7709368174103','7709368174158'
		,'7708988646397','7708988646342','7708994244266','7708994244242','7708994244204','7708994244280','7708994244297','7708994244211','7708994244259'
		,'7708994244273','7708944207983','7708944207952','7708944207969','7708944207907','7708944207938','7709398402665','7709398402689','7709398402658'
		,'7709398402603','7709049095901','7709049095925','7709462682108','7709462682122','7709246179374','7709246179398','7709246179350','7709246179381'
		,'7709246179305','7709246179329','7709246179343','7709246179336','7709246179312','7709071650826','7709876030427','7709664889305','7709582477677'
		,'7709582477622','7709368174165','7709368174127','7709368174141','7709368174110','7709664889398','7709664889350','7709664889381','7709664889367'
		,'7708994244228','7708994244235','7709664889329','7709664889336','7709558281024','7709558281093','7709558281048','7709368174196','7709315105488'
		,'7709315105471','7709315105464','7709950467903','7709071650819','7709071650888','7709071650895','7709071650871','7708932445878'
	)
*/

/*
UPDATE INVENTARIOS SET SINCRONIZADO = 1 
WHERE
	sku_erp NOT IN (
		'7709331922182','7709331922113','7709331922137','7709674536947','7709869679930','7709331922175','7709876030434','7709943088221','7709943088245'
		,'7709943088269','7709943088238','7709943088283','7709943088276','7708932445892','7709844673601','7709844673649','7709657780923','7709657780930'
		,'7709844673625','7709974453708','7709974453760','7709974453722','7709974453784','7709852727921','7708914128331','7709582477691','7709582477615'
		,'7709582477684','7709558281000','7709558281079','7709558281017','7709558281086','7709558281031','7709558281055','7709883567466','7709883567411'
		,'7708961038980','7709558281062','7709559417620','7709059511163','7709059511149','7709059511194','7709331922151','7709331922120','7709076863603'
		,'7709076863610','7709076863672','7709076863641','7709076863689','7709076863696','7709076863665','7709076863634','7709076863658','7709076863627'
		,'7709844673632','7709844673670','7709844673656','7709883567435','7709059511187','7708988646366','7708988646380','7708988646311','7708988646359'
		,'7708988646328','7708961038973','7708961038966','7708961038959','7708961038904','7708961038942','7708961038911','7708954212854','7708954212809'
		,'7708954212878','7708954212816','7708954212830','7708954212861','7708954212823','7708954212847','7708954212892','7709559417613','7709559417651'
		,'7708961038935','7709049095987','7709049095963','7709049095956','7709049095970','7709429257097','7709429257042','7709429257028','7709429257073'
		,'7709429257004','7709196350380','7709842559402','7709842559433','7709842559419','7709842559471','7709842559495','7709842559440','7709842559488'
		,'7709842559457','7709842559426','7709429257035','7709429257059','7709429257011','7709429257080','7709429257066','7709196350397','7709196350311'
		,'7709196350366','7709844673663','7709049095994','7709049095918','7709049095932','7709049095949','7709196350359','7709196350335','7709196350373'
		,'7709196350304','7709664889343','7709664889374','7709664889312','7709368174134','7709368174189','7709368174172','7709368174103','7709368174158'
		,'7708988646397','7708988646342','7708994244266','7708994244242','7708994244204','7708994244280','7708994244297','7708994244211','7708994244259'
		,'7708994244273','7708944207983','7708944207952','7708944207969','7708944207907','7708944207938','7709398402665','7709398402689','7709398402658'
		,'7709398402603','7709049095901','7709049095925','7709462682108','7709462682122','7709246179374','7709246179398','7709246179350','7709246179381'
		,'7709246179305','7709246179329','7709246179343','7709246179336','7709246179312','7709071650826','7709876030427','7709664889305','7709582477677'
		,'7709582477622','7709368174165','7709368174127','7709368174141','7709368174110','7709664889398','7709664889350','7709664889381','7709664889367'
		,'7708994244228','7708994244235','7709664889329','7709664889336','7709558281024','7709558281093','7709558281048','7709368174196','7709315105488'
		,'7709315105471','7709315105464','7709950467903','7709071650819','7709071650888','7709071650895','7709071650871','7708932445878'
	)
*/

/*
UPDATE INVENTARIOS SET SINCRONIZADO = 0
WHERE
	sku_erp IN (
		'7709331922182','7709331922113','7709331922137','7709674536947','7709869679930','7709331922175','7709876030434','7709943088221','7709943088245'
		,'7709943088269','7709943088238','7709943088283','7709943088276','7708932445892','7709844673601','7709844673649','7709657780923','7709657780930'
		,'7709844673625','7709974453708','7709974453760','7709974453722','7709974453784','7709852727921','7708914128331','7709582477691','7709582477615'
		,'7709582477684','7709558281000','7709558281079','7709558281017','7709558281086','7709558281031','7709558281055','7709883567466','7709883567411'
		,'7708961038980','7709558281062','7709559417620','7709059511163','7709059511149','7709059511194','7709331922151','7709331922120','7709076863603'
		,'7709076863610','7709076863672','7709076863641','7709076863689','7709076863696','7709076863665','7709076863634','7709076863658','7709076863627'
		,'7709844673632','7709844673670','7709844673656','7709883567435','7709059511187','7708988646366','7708988646380','7708988646311','7708988646359'
		,'7708988646328','7708961038973','7708961038966','7708961038959','7708961038904','7708961038942','7708961038911','7708954212854','7708954212809'
		,'7708954212878','7708954212816','7708954212830','7708954212861','7708954212823','7708954212847','7708954212892','7709559417613','7709559417651'
		,'7708961038935','7709049095987','7709049095963','7709049095956','7709049095970','7709429257097','7709429257042','7709429257028','7709429257073'
		,'7709429257004','7709196350380','7709842559402','7709842559433','7709842559419','7709842559471','7709842559495','7709842559440','7709842559488'
		,'7709842559457','7709842559426','7709429257035','7709429257059','7709429257011','7709429257080','7709429257066','7709196350397','7709196350311'
		,'7709196350366','7709844673663','7709049095994','7709049095918','7709049095932','7709049095949','7709196350359','7709196350335','7709196350373'
		,'7709196350304','7709664889343','7709664889374','7709664889312','7709368174134','7709368174189','7709368174172','7709368174103','7709368174158'
		,'7708988646397','7708988646342','7708994244266','7708994244242','7708994244204','7708994244280','7708994244297','7708994244211','7708994244259'
		,'7708994244273','7708944207983','7708944207952','7708944207969','7708944207907','7708944207938','7709398402665','7709398402689','7709398402658'
		,'7709398402603','7709049095901','7709049095925','7709462682108','7709462682122','7709246179374','7709246179398','7709246179350','7709246179381'
		,'7709246179305','7709246179329','7709246179343','7709246179336','7709246179312','7709071650826','7709876030427','7709664889305','7709582477677'
		,'7709582477622','7709368174165','7709368174127','7709368174141','7709368174110','7709664889398','7709664889350','7709664889381','7709664889367'
		,'7708994244228','7708994244235','7709664889329','7709664889336','7709558281024','7709558281093','7709558281048','7709368174196','7709315105488'
		,'7709315105471','7709315105464','7709950467903','7709071650819','7709071650888','7709071650895','7709071650871','7708932445878'
	)
*/