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
DECLARE @tabla      NVARCHAR(MAX)   =   
    @base_datos + '.dbo.t430_cm_pv_docto 
	WHERE
        f430_ind_estado     =   3
		AND 
        f430_ind_facturado  =   0
		AND 
        f430_id_cia         =   1
';
DECLARE @idDocumento            INT         =   201418;
DECLARE @descripcionConector    VARCHAR(50) =   'COMPROMISO_PEDIDOS';
DECLARE @indicaParalelismo      BIT         =   1;
DECLARE @IdFlete				NVARCHAR(20)	=   '1 111 1111 11';
DECLARE @IdBodega               VARCHAR(5)  =   'BD024';
 
IF OBJECT_ID('tempdb..##thm_pedidos_a_comprometer') IS NOT NULL DROP TABLE ##thm_pedidos_a_comprometer;
IF OBJECT_ID('tempdb..##thm_UnidadItemsPorComprometer') IS NOT NULL DROP TABLE ##thm_UnidadItemsPorComprometer;

EXEC('
	SELECT DISTINCT 
		f121_id_barras_principal
		, f122_id_unidad 
	INTO ##thm_UnidadItemsPorComprometer
	FROM OPENROWSET(
		''SQLNCLI''
		, ''' + @conexion + '''
		, ''
			SELECT *
			FROM '+@base_datos+'.dbo.t121_mc_items_extensiones
			LEFT JOIN '+@base_datos+'.dbo.t122_mc_items_unidades ON f121_rowid_item = f122_rowid_item
        ''
	)'
)

/* Crear tabla temporal global dinámicamente    */
EXEC('
    SELECT 
        t.*
        , O.orden_obj 
    INTO ##thm_pedidos_a_comprometer 
    FROM ordenes    AS  o 
    INNER JOIN OPENROWSET(
        ''SQLNCLI'', 
        ''' + @conexion + ''', 
        ''SELECT 
			f430_consec_docto
			,f430_referencia
			,f430_rowid 
		FROM ' + @tabla + '''
    )   AS  t   ON  o.id_orden  =   t.f430_referencia
    WHERE 
		o.id_estado =   3 
		AND 
		o.intentos  <=  3
/*      AND 
        (
            id_orden    =   ''#30432'' 
            OR 
            id_orden    =   ''#30433'' 
            OR 
            id_orden    =   ''#30434'' 
            OR
            id_orden    =   ''#30435''
        )
		id_orden    =   ''#30444''
*/
');
 
DECLARE @sql NVARCHAR(MAX);
 
/*  Construir consulta dinámica con JOIN a OPENROWSET   */
SET @sql = '
    SELECT
        ' + CAST(@idDocumento AS NVARCHAR) +		'   AS  idDocumento
        ,' + CAST(@indicaParalelismo AS NVARCHAR) +	'   AS  indicaParalelismo
        ,''' + @descripcionConector + '''			    AS  descripcion
        ,PAC.f430_referencia                            AS  idOrden
        ,(
            SELECT
                [Compromisos] = (
                    SELECT DISTINCT
                        PAC.f430_consec_docto						    AS  f430_consec_docto
                        ,m.f120_id									    AS	f431_id_item
                        ,ISNULL(TRIM(m.f121_id_ext1_detalle), '''')     AS	f431_id_ext1_detalle
						,ISNULL(TRIM(m.f121_id_ext2_detalle), '''')	    AS	f431_id_ext2_detalle
                        ,''' + @IdBodega + '''						    AS  f431_id_bodega
                        ,f122_id_unidad         					    AS  f431_id_unidad_medida
                        ,JSON_VALUE(LineItems.value, ''$.quantity'')    AS	f431_cant_base
                        ,m.f431_rowid								    AS	f431_nro_registro
                    FROM OPENJSON(PAC.orden_obj, ''$.line_items'')	    AS	LineItems
                        INNER JOIN variantes    AS  v   ON  v.id_variante   =   JSON_VALUE(LineItems.value, ''$.variant_id'')
					    INNER JOIN OPENROWSET(
					        ''SQLNCLI''
                            ,''' + @conexion + '''
                            ,''
                            	SELECT
                                    f431_rowid
                                    ,f431_rowid_pv_docto
                                    ,f120_id
                                    ,f121_id_ext1_detalle
                                    ,f121_id_ext2_detalle
                                    ,f121_id_barras_principal
                                FROM '+@base_datos+'.dbo.t431_cm_pv_movto
                                    INNER JOIN  '+@base_datos+'.dbo.t121_mc_items_extensiones   ON  f121_rowid      =   f431_rowid_item_ext
                                    INNER JOIN  '+@base_datos+'.dbo.t120_mc_items               ON  f121_rowid_item =   f120_rowid
                            ''
                        )   AS  m   ON  m.f431_rowid_pv_docto   =   PAC.f430_rowid 
                                        AND (
                                            m.f121_id_barras_principal  =   v.sku_erp 
                                            OR
                                            m.f121_id_barras_principal  =   ''' + @IdFlete + '''
                                        )
                        INNER JOIN  ##thm_UnidadItemsPorComprometer AS  uipc    ON  uipc.f121_id_barras_principal  =   m.f121_id_barras_principal
                    FOR JSON PATH
                )
                FOR JSON PATH
                ,WITHOUT_ARRAY_WRAPPER
            ) AS JSON
    FROM ##thm_pedidos_a_comprometer PAC
';
 
/*  Ejecutar consulta dinámica e insertar en @final */
INSERT INTO @final
EXEC sp_executesql @sql;
 
/*  Limpiar tablas temporales   */
IF OBJECT_ID('tempdb..##thm_pedidos_a_comprometer')     IS NOT NULL DROP TABLE ##thm_pedidos_a_comprometer;
IF OBJECT_ID('tempdb..##thm_UnidadItemsPorComprometer') IS NOT NULL DROP TABLE ##thm_UnidadItemsPorComprometer;

SELECT * FROM @final;