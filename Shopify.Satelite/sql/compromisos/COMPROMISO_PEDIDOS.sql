/** THERMOS - COMPROMISO DE PEDIDOS **/
DECLARE @final  TABLE   (
    idDocumento         INT
    ,indicaParalelismo  BIT
    ,descripcion        VARCHAR(50)
    ,idOrden            VARCHAR(50)
    ,json               VARCHAR(MAX)
);
DECLARE @conexion   NVARCHAR(MAX) = (
    SELECT TOP 1 cadena_conexion 
    FROM Conexiones 
    WHERE 
        id    =   2
);
DECLARE @base_datos NVARCHAR(MAX) = (
    SELECT TOP 1 base_datos 
    FROM Conexiones 
    WHERE 
        id    =   2
);
DECLARE @idDocumento            INT             =   201418;
DECLARE @descripcionConector    VARCHAR(50)     =   'COMPROMISO_PEDIDOS';
DECLARE @indicaParalelismo      BIT             =   1;
DECLARE @IdFlete				NVARCHAR(20)	=   '1 111 1111 11';
DECLARE @IdBodega1              VARCHAR(5)      =   'BD024';
DECLARE @IdBodega2              VARCHAR(5)      =   'BD027';
 
/* Crear tabla temporal global dinámicamente    */
DECLARE	@t430	TABLE	(
	f430_consec_docto			NVARCHAR(50)
	,f430_num_docto_referencia	NVARCHAR(50)
	,f430_rowid 				NVARCHAR(50)
);

INSERT INTO @t430 (f430_consec_docto, f430_num_docto_referencia, f430_rowid)
EXEC('
    SELECT 
		f430_consec_docto
		,f430_num_docto_referencia
		,f430_rowid
    FROM OPENROWSET(
        ''SQLNCLI'', 
        ''' + @conexion + ''', 
        ''
		SELECT 
			f430_consec_docto
			,f430_num_docto_referencia
			,f430_rowid 
		FROM	'	+@base_datos + '.dbo.t430_cm_pv_docto 
		WHERE
			f430_num_docto_referencia			IS NOT NULL
			AND
			TRIM(f430_num_docto_referencia)	!=	''''''''
			AND
			f430_ind_estado			=	3 
			AND 
			f430_ind_facturado		=	0 
			AND 
			f430_id_cia				=	1
    	''
	)
');

DECLARE @t431	TABLE (
	f431_rowid					NVARCHAR(50)
	,f431_rowid_pv_docto		NVARCHAR(50)
	,f431_cant1_pedida			NVARCHAR(50)
    ,f150_id			        NVARCHAR(50)
	,f120_id					NVARCHAR(50)
	,f121_id_ext1_detalle		NVARCHAR(50)
	,f121_id_ext2_detalle		NVARCHAR(50)
	,f121_id_barras_principal	NVARCHAR(50)
    ,f122_id_unidad             NVARCHAR(50)
);

INSERT INTO @t431 (f431_rowid, f431_rowid_pv_docto, f431_cant1_pedida, f150_id, f120_id, f121_id_ext1_detalle, f121_id_ext2_detalle, f121_id_barras_principal, f122_id_unidad)
EXEC('
	SELECT
        f431_rowid
		,f431_rowid_pv_docto
		,f431_cant1_pedida
        ,f150_id
		,f120_id
		,f121_id_ext1_detalle
		,f121_id_ext2_detalle
		,f121_id_barras_principal
        ,f122_id_unidad  
	FROM OPENROWSET(
		''SQLNCLI''
		,''' + @conexion + '''
		,''
			SELECT
				f431_rowid
				,f431_rowid_pv_docto
				,f431_cant1_pedida
                ,f150_id
				,f120_id
				,f121_id_ext1_detalle
				,f121_id_ext2_detalle
				,f121_id_barras_principal
                ,f122_id_unidad 
			FROM ' + @base_datos + '.dbo.T431_cm_pv_movto
                INNER JOIN ' + @base_datos + '.dbo.t150_mc_bodegas ON f431_rowid_bodega = f150_rowid
				INNER JOIN ' + @base_datos + '.dbo.t121_mc_items_extensiones ON f121_rowid = f431_rowid_item_ext
				INNER JOIN ' + @base_datos + '.dbo.t120_mc_items ON F121_rowid_item = f120_rowid
                LEFT JOIN ' + @base_datos + '.dbo.t122_mc_items_unidades ON f121_rowid_item = f122_rowid_item
            WHERE
                f150_id = ''''' + @IdBodega1 + '''''
                OR f150_id = ''''' + @IdBodega2 + '''''
		''
	)
');

SELECT
	@idDocumento AS idDocumento
	,@indicaParalelismo AS indicaParalelismo
    ,@descripcionConector AS descripcion
    ,pac.f430_num_docto_referencia AS idOrden
	,(
		SELECT
			[Compromisos] = (
				SELECT DISTINCT
					PAC.f430_consec_docto						AS	f430_consec_docto
					,t431.f120_id									AS	f431_id_item
					,ISNULL(TRIM(t431.f121_id_ext1_detalle), '')	AS	f431_id_ext1_detalle
					,ISNULL(TRIM(t431.f121_id_ext2_detalle), '')	AS	f431_id_ext2_detalle
--					,v.sku_erp									AS	f431_codigo_barras
					,t431.f431_cant1_pedida						AS	f431_cant_base
					,t431.f431_cant1_pedida						AS	f405_cant_por_remisionar_base
					,t431.f431_rowid							AS	f431_nro_registro
                    ,t431.f150_id                               AS  f431_id_bodega
                    ,t431.f122_id_unidad         				AS  f431_id_unidad_medida
				FROM @t431	AS	t431
				LEFT JOIN variantes	AS	v
					ON	t431.f121_id_barras_principal	=	v.sku_erp
				LEFT JOIN OPENJSON(o.orden_obj, '$.line_items') AS LineItems	
					ON	v.id_variante	=	JSON_VALUE(LineItems.value, '$.variant_id')
				WHERE
					t431.f431_rowid_pv_docto	=	PAC.f430_rowid
					AND	(
						t431.f121_id_barras_principal	=	v.sku_erp	
						OR
						t431.f121_id_barras_principal	=	@IdFlete
					)
				FOR JSON PATH
			)
		FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
	) AS JSON
FROM @t430	AS	pac
	INNER JOIN	ordenes	AS	o	ON	o.id_orden	=	pac.f430_num_docto_referencia
WHERE 
	o.id_estado = 3 
	AND 
	o.intentos <= 3