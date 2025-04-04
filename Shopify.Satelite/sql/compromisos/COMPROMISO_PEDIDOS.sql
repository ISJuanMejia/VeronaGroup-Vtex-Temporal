DECLARE @final TABLE (idDocumento INT, indicaParalelismo BIT, descripcion VARCHAR(50), idOrden VARCHAR(50), json VARCHAR(MAX));
DECLARE @conexion NVARCHAR(MAX) = (SELECT TOP 1 cadena_conexion FROM Conexiones);
DECLARE @base_datos NVARCHAR(MAX) = (SELECT TOP 1 base_datos FROM Conexiones);
--DECLARE @tabla NVARCHAR(MAX) = @base_datos + '.dbo.t430_cm_pv_docto  ';

DECLARE @tabla NVARCHAR(MAX) = @base_datos + '.dbo.t430_cm_pv_docto WHERE f430_id_cia = 1 and f430_ts > ''''2025-03-04 00:00:00'''''
DECLARE @idDocumento INT = 201418;
DECLARE @descripcionConector VARCHAR(50) = 'COMPROMISO_PEDIDOS';
DECLARE @indicaParalelismo BIT = 1;
 
IF OBJECT_ID('tempdb..##pedidos_a_comprometer') IS NOT NULL DROP TABLE ##pedidos_a_comprometer;
 
DECLARE @tablaUnidad NVARCHAR(MAX) = @base_datos + '.dbo.v121 inner join '
DECLARE @tablaBodegas NVARCHAR(max) = @base_datos +'.dbo.t150_mc_bodegas	on	f150_id_cia = v121_id_cia where v121_id_cia =  1 and  f150_id = ''''BD024'''''

exec ('SELECT * into ##Unidades_Medida_Productos FROM  OPENROWSET(''SQLNCLI'', ''' + @conexion + ''', ''SELECT v121_id_barras_principal 
					,v121_id_unidad_inventario
					,f150_id FROM ' + @tablaUnidad + @tablaBodegas +''')')

					--select * from ##Unidades_Medida_Productos

-- Crear tabla temporal global dinámicamente
EXEC('
    SELECT t.*, O.orden_obj 
    INTO ##pedidos_a_comprometer 
    FROM ordenes o 
    INNER JOIN OPENROWSET(
        ''SQLNCLI'', 
        ''' + @conexion + ''', 
        ''SELECT f430_consec_docto, f430_num_docto_referencia, f430_rowid FROM ' + @tabla + '''
    ) AS t ON o.id_orden = t.f430_num_docto_referencia
    --WHERE o.id_estado = 3 AND o.intentos <= 3
');

--SELECT * FROM ##pedidos_a_comprometer
 
DECLARE @sql NVARCHAR(MAX);
 
-- Construir consulta dinámica con JOIN a OPENROWSET
SET @sql = '
    SELECT
        ' + CAST(@idDocumento AS NVARCHAR) +		' AS idDocumento,
        ' + CAST(@indicaParalelismo AS NVARCHAR) +	' AS indicaParalelismo,
        ''' + @descripcionConector + '''			  AS descripcion,
        PAC.f430_num_docto_referencia AS idOrden,
        (
            SELECT
                [Compromisos] = (
                    SELECT
                        PAC.f430_consec_docto						AS	f430_consec_docto,
                        v.sku_erp									AS	f431_codigo_barras,
						''BD024''									AS f431_id_bodega	,
						v121_id_unidad_inventario					AS  f431_id_unidad_medida,
                        JSON_VALUE(LineItems.value, ''$.quantity'')	AS	f431_cant_base,
						m.f431_rowid								AS	f431_nro_registro
                    FROM OPENJSON(PAC.orden_obj, ''$.line_items'')	AS	LineItems
                    INNER JOIN variantes v ON v.id_variante = JSON_VALUE(LineItems.value, ''$.variant_id'')
					INNER JOIN OPENROWSET(
					''SQLNCLI'', 
					''' + @conexion + ''', 
					''
					SELECT
						f430_rowid,
						f431_rowid, 
						f431_rowid_pv_docto,
						f120_id,
						f121_id_ext1_detalle,
						f121_id_ext2_detalle,
						f121_id_barras_principal
						--v121_id_unidad_inventario						

					FROM '+@base_datos +'.dbo.t430_cm_pv_docto
						INNER JOIN  '+@base_datos +'.dbo.t431_cm_pv_movto  ON f431_rowid_pv_docto=f430_rowid
						INNER JOIN  '+@base_datos +'.dbo.t121_mc_items_extensiones  ON f431_rowid_item_ext=f121_rowid
						INNER JOIN  '+@base_datos +'.dbo.t120_mc_items ON f121_rowid_item=f120_rowid''
					) AS m ON m.f430_rowid = PAC.f430_rowid AND m.f121_id_barras_principal = v.sku_erp
							left join ##Unidades_Medida_Productos me on me.v121_id_barras_principal = v.sku_erp
                    FOR JSON PATH
                )
            FOR JSON PATH, WITHOUT_ARRAY_WRAPPER
        ) AS JSON
    FROM ##pedidos_a_comprometer PAC
	INNER JOIN  ordenes ON ordenes.id_orden = PAC.f430_num_docto_referencia
	WHERE id_estado = 3
';


 
-- Ejecutar consulta dinámica e insertar en @final
INSERT INTO @final
EXEC sp_executesql @sql;
 
-- Limpiar tablas temporales
IF OBJECT_ID('tempdb..##pedidos_a_comprometer') IS NOT NULL DROP TABLE ##pedidos_a_comprometer;
IF OBJECT_ID('tempdb..##Unidades_Medida_Productos') IS NOT NULL DROP TABLE ##Unidades_Medida_Productos;

 
SELECT * FROM @final;





