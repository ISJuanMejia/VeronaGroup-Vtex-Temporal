/** THERMOS - DESCARGA DE INVENTARIO DESDE SIESA **/
DECLARE @json               NVARCHAR(MAX);
DECLARE @conexion           VARCHAR(200)
DECLARE @bd                 VARCHAR(200)
DECLARE @IdBodegaERP_1      VARCHAR(5)	=	'BD024';
DECLARE @IdBodegaERP_2      VARCHAR(5)	=	'BD027';
DECLARE @IdBodegaShopify_1  VARCHAR(20) =   '78007632091';
DECLARE @IdBodegaShopify_2  VARCHAR(20) =   '81639637211';

BEGIN TRY
    SELECT TOP 1 
        @conexion   =   cadena_conexion
        ,@bd        =   base_datos 
    FROM conexiones
    
    /*  Obtiene inventarios siesa    */
    EXEC(N'
        SELECT a.* 
	    INTO ##thm_inventariosiesa
        FROM OPENROWSET(
            ''sqlncli''
            ,''' + @conexion + '''
            ,''
                SELECT
                    CASE
                        WHEN 
                            FORMAT(
                                (f400_cant_existencia_1 - (f400_cant_comprometida_1 + f400_cant_pos_1))
                                , ''''####''''
                            )   IS NULL
					        THEN    0
                        ELSE    
                            FORMAT(
                                (f400_cant_existencia_1 - (f400_cant_comprometida_1 + f400_cant_pos_1))
                                ,''''####''''
                            )
			        END AS  cantidad
			        ,v121_id_barras_principal   AS  codigo_barras
			        ,v121_descripcion			AS	descripcion
			        ,f150_id					AS	bodega
		        FROM    ' + @bd + '.dbo.t400_cm_existencia
                    INNER JOIN  ' + @bd + '.dbo.v121	        ON  v121.v121_rowid_item_ext    =   t400_cm_existencia.f400_rowid_item_ext
                    INNER JOIN  ' + @bd + '.dbo.t150_mc_bodegas ON  f400_rowid_bodega           =   f150_rowid
                                                                    AND
                                                                    f400_id_cia                 =   f150_id_cia
                WHERE
                    v121_id_barras_principal    IS NOT NULL
                    AND
                    (
                        f150_id =   ''''' + @IdBodegaERP_1 + '''''
                        OR
                        f150_id =   ''''' + @IdBodegaERP_2 + '''''
                    ) 
            ''
        )   AS  a'
	);
	
	-- obtiene inventory_item_id necesario para shopi y mapea las bodegas con el id_location
	SELECT DISTINCT 
		JSON_VALUE(variante_obj, '$.inventory_item_id')	AS	inventory_item_id
		,JSON_VALUE(variante_obj, '$.barcode')			AS	barcode
		,inv.cantidad
		,CASE
            WHEN inv.bodega = @IdBodegaERP_1 THEN @IdBodegaShopify_1
            WHEN inv.bodega = @IdBodegaERP_2 THEN @IdBodegaShopify_2
        END								                AS	id_location
--      ,i.locacion										AS	id_location
		,inv.bodega									    AS	bodega
		,JSON_VALUE(variante_obj, '$.id')				AS	id_variante
		,(
			JSON_QUERY(
				(
					SELECT
						CASE
                            WHEN inv.bodega = @IdBodegaERP_1 THEN @IdBodegaShopify_1
                            WHEN inv.bodega = @IdBodegaERP_2 THEN @IdBodegaShopify_2
                        END									                AS location_id
--                      ,i.locacion											AS	location_id
						,JSON_VALUE(variante_obj, '$.inventory_item_id')	AS	inventory_item_id
						,inv.cantidad										AS	available
					FOR JSON PATH
                    ,WITHOUT_ARRAY_WRAPPER
				)
			)
		)												AS	inventario_obj
	INTO #thm_TmpVariantes
	FROM variantes v
	--INNER JOIN inventario_bodega_ecommerce i	ON	i.inventory_item_id	=	JSON_VALUE(variante_obj, '$.inventory_item_id')
	INNER JOIN ##thm_Inventariosiesa inv			ON	inv.codigo_barras	=	JSON_VALUE(variante_obj, '$.barcode') 
                                                        AND 
                                                        (
                                                            inv.bodega          =   @IdBodegaERP_1
                                                            OR
                                                            inv.bodega          =   @IdBodegaERP_2
                                                        )

	SELECT * FROM #thm_TmpVariantes
END TRY
BEGIN CATCH
    SELECT
		CAST(1 AS BIT)						AS	indicaError
		,CONCAT('Error: ', ERROR_MESSAGE())	AS	descripcionError
	GOTO CLEANUP
END CATCH
CLEANUP:
IF OBJECT_ID('tempdb..##thm_Inventariosiesa')	IS NOT NULL DROP TABLE	##thm_Inventariosiesa;
IF OBJECT_ID('tempdb..#thm_TmpVariantes')		IS NOT NULL DROP TABLE	#thm_TmpVariantes;