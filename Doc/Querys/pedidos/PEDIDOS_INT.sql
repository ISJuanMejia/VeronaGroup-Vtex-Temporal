/** THERMOS - CREACIÓN DE PEDIDOS **/
/*
	============================================================================
	THERMOS - CREACIÓN DE PEDIDOS (PEDIDOS_INT.sql)
	----------------------------------------------------------------------------
	Descripción:
	-------------
	Este procedimiento realiza la integración de pedidos provenientes de Shopify 
	hacia el sistema interno de Thermos. El proceso incluye la validación, 
	transformación y preparación de la información de los pedidos para su 
	posterior procesamiento en el sistema ERP.

	Funcionalidad principal:
	------------------------
	1. Obtiene las órdenes pendientes de integración desde la tabla 'ordenes', 
	   excluyendo aquellas ya creadas en el sistema destino.
	2. Actualiza el estado de las órdenes procesadas.
	3. Para cada orden:
		- Extrae y transforma la información relevante del pedido en formato JSON.
		- Determina el cliente asociado, sucursal, tipo de cliente y fechas de entrega.
		- Procesa los movimientos de inventario asociados a los productos del pedido, 
		  considerando descuentos, obsequios y asignación de bodegas.
		- Valida y agrega los cargos por envío si existen.
		- Procesa y clasifica los descuentos aplicados a nivel de línea o global.
		- Prepara la estructura final del pedido en formato JSON para su integración.
	4. Maneja errores mediante TRY/CATCH, devolviendo información detallada en caso de fallo.

	Tablas temporales utilizadas:
	-----------------------------
	- @final: Almacena el resultado final de cada pedido procesado.
	- @tmpDescuento: Guarda información de descuentos por línea.
	- @OrdenesCreadas: Identifica órdenes ya integradas.
	- @UnidadItems: Relaciona códigos de barras con unidades de medida.
	- @Pedidos: Encabezados de los pedidos a integrar.
	- @Movimientos: Detalle de movimientos de inventario por pedido.
	- @ShippingLines: Información de cargos por envío.
	- @Ordenes: Órdenes a procesar en el ciclo principal.

	Consideraciones:
	----------------
	- El proceso utiliza OPENROWSET para consultar información en bases de datos remotas.
	- Se emplean funciones JSON para extraer y manipular datos provenientes de Shopify.
	- El procedimiento está diseñado para ser ejecutado en modo transaccional, 
	  asegurando la consistencia de los datos.
	- Incluye lógica para el manejo de obsequios, descuentos y cargos por envío.

	Parámetros y variables clave:
	-----------------------------
	- @idDocumento, @descripcion: Identificadores del proceso.
	- @conexion, @base_datos: Información de conexión a la base de datos destino.
	- @IdSucursal, @TipoClienteFactura, @id_bodega_principal, @id_bodega_preventa: 
	  Parámetros de configuración para la integración.
	- @NumDiasEntrega: Días estimados de entrega.
	- @IdMotivoProducto, @IdMotivoObsequio, @IdMotivoFlete: Motivos para movimientos de inventario.
	- @ListaPrecioProducto, @ListaPrecioFlete: Listas de precios aplicables.
	- @IdClientePredeterminado: Cliente por defecto en caso de no encontrar información válida.

	Salida:
	-------
	- Devuelve un conjunto de resultados en formato JSON con la estructura de pedidos 
	  listos para ser integrados en el sistema ERP.
	- En caso de error, retorna información detallada del mismo.

	============================================================================
*/
SET XACT_ABORT ON;

BEGIN TRY
	DECLARE	@final			TABLE	(
		idDocumento			INT
		,indicaParalelismo	BIT
		,descripcion		VARCHAR(100)
		,idOrden			VARCHAR(50)
		,json				VARCHAR(MAX)
	)
	DECLARE @tmpDescuento	TABLE ( 
		[row]	INT
		,amount	NVARCHAR(20)
	)

	DECLARE	@order						VARCHAR(30)
	DECLARE @paymentType				NVARCHAR(MAX)
	DECLARE @paymentValue				NVARCHAR(MAX)
	DECLARE	@total						INT;
	DECLARE	@counter					INT				=	1;
	DECLARE	@json						VARCHAR(MAX)	=	'';
	DECLARE	@idDocumento				INT				=	204171
			,@indicaParalelismo			BIT				=	0
			,@descripcion				VARCHAR(100)	=	'PEDIDOS_INT'
	DECLARE @conexion					NVARCHAR(MAX)	=	(SELECT TOP 1 cadena_conexion FROM Conexiones)
	DECLARE @base_datos					NVARCHAR(MAX)	=	(SELECT TOP 1 base_datos FROM Conexiones)
	DECLARE	@IdSucursal					VARCHAR(3)		=	'WEB'
	DECLARE	@TipoClienteFactura			VARCHAR(4)		=	'C001'
	DECLARE	@id_bodega_principal		VARCHAR(5)		=	'BD024'
	DECLARE	@id_bodega_preventa			VARCHAR(5)		=	'BD027'
	DECLARE @NumDiasEntrega				INT				=	1
	DECLARE	@IdMotivoProducto			VARCHAR(2)		=	'01'
	DECLARE @IdMotivoObsequio			VARCHAR(2)		=	'03'
	DECLARE	@IdMotivoFlete				VARCHAR(2)		=	'01'
	DECLARE @ListaPrecioProducto		VARCHAR(3)		=	'004'	/*001 Cerrada, 004 abierta*/
	DECLARE @IdFlete					VARCHAR(20)		=	'1 111 1111 11'
	DECLARE @UnidadMedidaDefecto		VARCHAR(4)		=	'UND';
	DECLARE	@UnidadMedidaFlete			VARCHAR(4)		=	'UND'
	DECLARE @ListaPrecioFlete			VARCHAR(3)		=	'999'
	DECLARE @IdClientePredeterminado	VARCHAR(40)		=	'901037498'
    DECLARE @IndObsequio                INT             =   0   
    DECLARE @IndImpuestoAsumidoProducto INT             =   0
	DECLARE @IndImpuestoAsumidoObsequio INT             =   1
	
	DECLARE	@OrdenesCreadas	TABLE	(
		f430_num_docto_referencia	VARCHAR(50)
	)

	INSERT INTO @OrdenesCreadas
	EXEC('
		SELECT DISTINCT 
			f430_num_docto_referencia
		FROM OPENROWSET(
			''SQLNCLI''
			, ''' + @conexion + '''
			, ''
				SELECT
					f430_num_docto_referencia 
				FROM ' + @base_datos + '.dbo.t430_cm_pv_docto 
				WHERE
					f430_ind_estado != 9 
					AND 
					f430_id_cia = 1''
		)'
	)

	DECLARE	@UnidadItems	TABLE	(
		f121_id_barras_principal	VARCHAR(50)
		,f122_id_unidad				VARCHAR(4)
	)

	INSERT INTO @UnidadItems
	EXEC('
		SELECT DISTINCT 
			f121_id_barras_principal
			,f122_id_unidad
		FROM OPENROWSET(
			''SQLNCLI''
			, ''' + @conexion + '''
			, ''
			SELECT
				f121_id_barras_principal
				,f122_id_unidad
			FROM '+@base_datos+'.dbo.t121_mc_items_extensiones
			LEFT JOIN '+@base_datos+'.dbo.t122_mc_items_unidades ON f121_rowid_item = f122_rowid_item''
		)'
	)

	DECLARE	@inventario_erp	TABLE	(
		id_variante	NVARCHAR(30)
		,sku_erp	NVARCHAR(30)
		,disponible	INT
		,bodega_erp	NVARCHAR(10)
	)

	INSERT INTO @inventario_erp
	SELECT
		id_variante
		,sku_erp
		,disponible = CONVERT(INT,JSON_VALUE(inventario_obj, '$.available'))
		,bodega
	FROM inventarios

	DECLARE @Pedidos	TABLE (
		f430_id_fecha				VARCHAR(8)
		,f430_id_tercero_fact		VARCHAR(40)
		,f430_id_sucursal_fact		VARCHAR(3)
		,f430_id_tercero_rem		VARCHAR(40)
		,f430_id_sucursal_rem		VARCHAR(3)
		,f430_id_tipo_cli_fact		VARCHAR(4)
		,f430_fecha_entrega			VARCHAR(8)
		,f430_num_dias_entrega		INT
		,f430_num_docto_referencia	VARCHAR(50)
		,f430_referencia			VARCHAR(50)
		,f430_notas					VARCHAR(1000)
	)
	
	DECLARE	@Movimientos	TABLE(
		id_movimiento			VARCHAR(50)
		,f431_nro_registro		INT
		,f431_codigo_barras		VARCHAR(50)
		,inventario_bodega_erp	INT
		,f431_id_bodega			VARCHAR(5)
		,f431_id_motivo			VARCHAR(2)
		,f431_ind_obsequio		INT
		,f431_fecha_entrega		VARCHAR(8)
		,f431_num_dias_entrega	INT
		,f431_id_lista_precio	VARCHAR(3)
		,f431_id_unidad_medida	VARCHAR(4)
		,f431_cant_pedida_base	INT
		,f431_precio_unitario	DECIMAL(18,2)
		,f431_ind_impto_asumido	INT
	)

	DECLARE @ShippingLines TABLE (
		amount NVARCHAR(20)
	)

	DECLARE	@Ordenes	TABLE(
		id_orden	VARCHAR(50)
		,orden_obj	VARCHAR(MAX)
	)

	INSERT INTO @Ordenes
	SELECT TOP 20
		id_orden
		,orden_obj
	FROM	ordenes 
	LEFT JOIN	@OrdenesCreadas	AS	oc	ON	oc.f430_num_docto_referencia	=	REPLACE(id_orden, '"', '')
	WHERE
		id_estado	=	2
		AND
		intentos	<=	3 
		AND
		oc.f430_num_docto_referencia	IS NULL
	/*
		AND 
		id_orden	IN ('THM-3427')
	*/
 
	UPDATE ordenes
	SET id_estado	=	3
	WHERE 
		id_estado	=	2 
		AND 
		intentos	<=	3
		AND 
		id_orden	IN	(
			SELECT
				REPLACE(id_orden, '"', '')
			FROM @OrdenesCreadas	AS	oc
			WHERE 
				oc.f430_num_docto_referencia	=	REPLACE(id_orden, '"', '')
		);
	SET 
		@total	=	(SELECT COUNT(*) FROM @Ordenes);

	WHILE	@counter	<=	@total
	BEGIN
		BEGIN TRY
			SET @json = (
				SELECT
					orden_obj
				FROM (
					SELECT
						orden_obj
						,row_number() OVER (
							ORDER BY (SELECT null)
						)	AS	rn
					FROM @Ordenes
				)	AS	temp
				WHERE
					rn	=	@counter
			);

			SET	@order	=	JSON_VALUE(@json, '$.name')

			DECLARE	@IdTercero	NVARCHAR(40)	=	
				CASE
					WHEN 
					TRY_CAST(
						REPLACE(
							dbo.fn_KeepNumbersHyphen(
								JSON_VALUE(
									@json
									, '$.billing_address.company'
								)
							)
							, '-'
							, ''
						) AS DECIMAL(30,0)
					) IS NOT NULL 
					THEN
						dbo.fn_KeepNumbersHyphen(
							JSON_VALUE(@json, '$.billing_address.company')
						)
				WHEN 
					TRY_CAST(
						REPLACE(
							dbo.fn_KeepNumbersHyphen(
								JSON_VALUE(
									@json
									, '$.customer.default_address.company'
								)
							)
							, '-'
							, ''
						) AS DECIMAL(30,0)
					) IS NOT NULL 
					THEN
						dbo.fn_KeepNumbersHyphen(
							JSON_VALUE(@json, '$.customer.default_address.company')
						)
				ELSE @IdClientePredeterminado
				END;

			SET @IdTercero = 
				CASE
					WHEN	dbo.fn_KeepNumbersHyphen(@IdTercero)	LIKE		'%-%'		THEN	LEFT(@IdTercero, (CHARINDEX('-', @IdTercero) - 1))	/* Si contiene guion es NIT */
					ELSE	@IdTercero																		/* Cualquier otro caso es Cédula */
				END;

			/*	Encabezado	*/
			INSERT INTO @Pedidos
			SELECT
				f430_id_fecha				=	FORMAT(GETDATE(), 'yyyyMMdd')
				,f430_id_tercero_fact		=	@IdTercero
				,f430_id_sucursal_fact		=	@IdSucursal
				,f430_id_tercero_rem		=	@IdTercero
				,f430_id_sucursal_rem		=	@IdSucursal
				,f430_id_tipo_cli_fact		=	@TipoClienteFactura
				,f430_fecha_entrega			=	FORMAT(DATEADD(DAY, @NumDiasEntrega, GETDATE()), 'yyyyMMdd')
				,f430_num_dias_entrega		=	@NumDiasEntrega
				,f430_num_docto_referencia	=	@order
				,f430_referencia			=	''
				,f430_notas					=	@order
			/*	
				* Movimiento
			*/
			;WITH Movs AS (
				SELECT
					id_movimiento			=	JSON_VALUE(LineItems.value, '$.id')
					,f431_codigo_barras		=	ISNULL(v.sku_erp, '')
					,inventario_bodega_erp	=	I.disponible - CONVERT(INT, JSON_VALUE(LineItems.value, '$.quantity'))
					,f431_id_bodega			=	@id_bodega_principal
					,f431_id_motivo			=
						CASE
							WHEN
								JSON_VALUE(LineItems.value, '$.price') = '0.00'
								THEN @IdMotivoObsequio
							WHEN 
								NOT EXISTS (
									SELECT 1 FROM OPENJSON(LineItems.value, '$.discount_allocations')
								)
								THEN @IdMotivoProducto
							WHEN 
								EXISTS (
									SELECT 1 FROM OPENJSON(LineItems.value, '$.discount_allocations')
								)
								THEN (
									SELECT TOP 1
										CASE 
											WHEN
												CAST(
													ROUND(
														CAST(
															REPLACE(
																JSON_VALUE(LineItems.value, '$.price')
																, ','
																, '.'
															) AS DECIMAL(18,2)
														), 2
													) AS DECIMAL(18,2)
												) - CAST(
													ROUND(
														CAST(
															REPLACE(
																JSON_VALUE(da.value, '$.amount')
																, ','
																, '.'
															) AS DECIMAL(18,2)
														), 2
													) AS DECIMAL(18,2)
												) = 0
												THEN @IdMotivoObsequio
											WHEN
												CAST(
													ROUND(
														CAST(
															REPLACE(
																JSON_VALUE(LineItems.value, '$.price')
																, ','
																, '.'
															) AS DECIMAL(18,2)
														), 2
													) AS DECIMAL(18,2)
												) - CAST(
													ROUND(
														CAST(
															REPLACE(
																JSON_VALUE(da.value, '$.amount')
																, ','
																, '.'
															) AS DECIMAL(18,2)
														), 2
													) AS DECIMAL(18,2)
												) != 0
												THEN @IdMotivoProducto
										END
									FROM OPENJSON(LineItems.value, '$.discount_allocations') as da
								)
						END
					,f431_ind_obsequio		=	
						CASE
							WHEN
								JSON_VALUE(LineItems.value, '$.price') = '0.00'
								THEN 1
							WHEN NOT EXISTS (SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations'))
								THEN 0
							WHEN EXISTS (SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations'))
								THEN (
									SELECT TOP 1
										CASE 
											WHEN CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(LineItems.value, '$.price')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) - CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(da.value, '$.amount')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) = 0 THEN 1
											WHEN CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(LineItems.value, '$.price')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) - CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(da.value, '$.amount')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) != 0 THEN 0
										END
									FROM OPENJSON(LineItems.value, '$.discount_allocations') as da
								)
						END
					,f431_fecha_entrega		=	FORMAT(DATEADD(DAY, @NumDiasEntrega, GETDATE()), 'yyyyMMdd')
					,f431_num_dias_entrega	=	@NumDiasEntrega
					,f431_id_lista_precio	=	@ListaPrecioProducto
					,f431_id_unidad_medida	=	ISNULL(TRIM(f122_id_unidad), @UnidadMedidaDefecto)
					,f431_cant_pedida_base	=	JSON_VALUE(LineItems.value, '$.quantity')
					,f431_precio_unitario	=	
						CASE
							WHEN
								JSON_VALUE(LineItems.value, '$.price') = '0.00'
								THEN '1.0'
							ELSE
								JSON_VALUE(LineItems.value, '$.price')
						END
					,f431_ind_impto_asumido	=
						CASE
							WHEN
								JSON_VALUE(LineItems.value, '$.price') = '0.00'
								THEN @IndImpuestoAsumidoObsequio
							WHEN 
								NOT EXISTS (
									SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations')
								)
								THEN @IndImpuestoAsumidoProducto
							WHEN 
								EXISTS (
									SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations')
								)
								THEN (
									SELECT TOP 1
										CASE 
											WHEN CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(LineItems.value, '$.price')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) - CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(da.value, '$.amount')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) = 0 THEN @IndImpuestoAsumidoObsequio
											WHEN CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(LineItems.value, '$.price')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) - CAST(
												ROUND(
													CAST(
														REPLACE(
															JSON_VALUE(da.value, '$.amount')
															, ','
															, '.'
														) AS DECIMAL(18,2)
													), 2
												) AS DECIMAL(18,2)
											) != 0 THEN @IndImpuestoAsumidoProducto
										END
									FROM OPENJSON(LineItems.value, '$.discount_allocations') as da
								)
						END
				FROM	OPENJSON(@json, '$.line_items')	AS	LineItems
				LEFT JOIN	variantes		AS	v	
					ON	v.id_variante				=	JSON_VALUE(LineItems.value, '$.variant_id')
				LEFT JOIN	@UnidadItems	AS	ui	
					ON	ui.f121_id_barras_principal =	v.sku_erp
				LEFT JOIN	@inventario_erp		AS	i	
					ON	
						I.id_variante				=	v.id_variante
						AND
						I.bodega_erp					=	@id_bodega_principal
				WHERE
					JSON_VALUE(LineItems.value, '$.gift_card') = 'false'
			)

			INSERT INTO @Movimientos
			SELECT
				id_movimiento			=	id_movimiento
				,f431_nro_registro		=	ROW_NUMBER() OVER (ORDER BY id_movimiento, f431_id_bodega)
				,f431_codigo_barras		=	f431_codigo_barras
				,inventario_bodega_erp	=	inventario_bodega_erp
				,f431_id_bodega			=	f431_id_bodega
				,f431_id_motivo			=	f431_id_motivo
				,f431_ind_obsequio		=	f431_ind_obsequio
				,f431_fecha_entrega		=	f431_fecha_entrega
				,f431_num_dias_entrega	=	f431_num_dias_entrega
				,f431_id_lista_precio	=	f431_id_lista_precio
				,f431_id_unidad_medida	=	f431_id_unidad_medida
				,f431_cant_pedida_base	=	f431_cant_pedida_base
				,f431_precio_unitario	=	f431_precio_unitario
				,f431_ind_impto_asumido	=	f431_ind_impto_asumido
			FROM Movs

			UPDATE M
			SET M.f431_id_bodega = @id_bodega_preventa
			FROM @Movimientos	AS	M
				LEFT JOIN @inventario_erp	AS	I	
					ON 
						I.sku_erp		=	M.f431_codigo_barras 
						AND
						I.bodega_erp	=	@id_bodega_preventa
			WHERE 
				M.inventario_bodega_erp	<	0 
				AND
				(
					I.disponible - M.f431_cant_pedida_base	>=	0
				)

			UPDATE 
				Inv
			SET
				Inv.sincronizado	=	0
			FROM Inventarios	AS	Inv
				INNER JOIN
					variantes	AS	v
						ON Inv.sku_erp		=	v.sku_erp
				INNER JOIN 
					OPENJSON(@json, '$.line_items')	AS	LineItems 
						ON v.id_variante	=	JSON_VALUE(LineItems.value, '$.variant_id');

			/*	valida si tiene envio	*/
			INSERT INTO @ShippingLines
			SELECT
				amount	=	JSON_VALUE(sl.value, '$.price')
			FROM OPENJSON(@json,'$.shipping_lines')	AS	sl

			IF EXISTS (
				SELECT
					amount
				FROM	@ShippingLines 
				WHERE	
					amount	!=	'0.00'
					AND 
					amount  !=	'0'
					AND
					amount  IS NOT NULL
			)
			BEGIN
				INSERT INTO	@Movimientos
				SELECT
					id_movimiento			=	'0'
					,f431_nro_registro		=	0
					,f431_codigo_barras 	=	@IdFlete
					,inventario_bodega_erp	=	0
					,f431_id_bodega			=	@id_bodega_principal
					,f431_id_motivo			=	@IdMotivoFlete
					,f431_ind_obsequio		=	@IndObsequio
					,f431_fecha_entrega		=	FORMAT(DATEADD(DAY, @NumDiasEntrega, GETDATE()), 'yyyyMMdd')
					,f431_num_dias_entrega	=	@NumDiasEntrega
					,f431_id_lista_precio	=	@ListaPrecioFlete
					,f431_id_unidad_medida	=	@UnidadMedidaFlete
					,f431_cant_pedida_base	=	1
					,f431_precio_unitario	=
						CAST(
							ROUND(
								CAST(
									REPLACE(
										JSON_VALUE(sl.value, '$.price')
										, ','
										, '.'
									) AS DECIMAL(18,2)
								) --/ 1.19
								, 2
							) AS DECIMAL(18,2)
						)
					,f431_ind_impto_asumido	=	@IndImpuestoAsumidoProducto
				FROM OPENJSON(@json, '$.shipping_lines')	AS	sl
			END

			/*	Valida el descuento	*/
			IF EXISTS (SELECT value FROM OPENJSON(@json,'$.discount_applications'))
			BEGIN
				DECLARE	@DescuentosTemp	TABLE(
					discount_applications	NVARCHAR(MAX)
					,[value]				NVARCHAR(5)
					,[name]					VARCHAR(10)
					,[target_type]			VARCHAR(50)
					,[value_type]			VARCHAR(50)
					,[json]					NVARCHAR(MAX)
				)

				DELETE @DescuentosTemp
			
				INSERT INTO @DescuentosTemp
				SELECT 
					* 
					,@json AS json
				FROM OPENJSON(@json) WITH (
					discount_applications	NVARCHAR(MAX)	'$.discount_applications[0].type'
					,[value] 				NVARCHAR(5)		'$.discount_applications[0].value'
					,[name] 				VARCHAR(10)		'$.name'
					,[target_type] 			VARCHAR(50)		'$.discount_applications[0].target_type'
					,[value_type] 			VARCHAR(50)		'$.discount_applications[0].value_type'
				) AS c1

				/*  Valida descuento por línea  */
				IF EXISTS (SELECT target_type FROM @Descuentostemp WHERE target_type='line_item')
				BEGIN
					DECLARE	@LineItemDiscounts	TABLE(
						f431_nro_registro		VARCHAR(50)
						,f432_vlr_uni			FLOAT
						,item_discount_price	FLOAT
					)

					DELETE @LineItemDiscounts

					INSERT INTO @LineItemDiscounts
					SELECT
						f431_nro_registro		=	m.f431_nro_registro
						,f432_vlr_uni			=	CONVERT(MONEY,JSON_VALUE(Discount.value, '$.amount')) / CONVERT(MONEY,JSON_VALUE(LineItems.value, '$.quantity'))
						,item_discount_price	=	(CONVERT(MONEY,JSON_VALUE(LineItems.value, '$.price')) * CONVERT(MONEY,JSON_VALUE(LineItems.value, '$.quantity'))) - CONVERT(MONEY,JSON_VALUE(Discount.value, '$.amount'))
					FROM @Movimientos AS m
					LEFT JOIN OPENJSON(@json, '$.line_items') AS LineItems ON JSON_VALUE(LineItems.value, '$.id') = m.id_movimiento
					CROSS APPLY OPENJSON(LineItems.value, '$.discount_allocations') AS Discount

					UPDATE m
					SET 
						m.f431_id_motivo			=	@IdMotivoObsequio
						,m.f431_ind_obsequio		=	1
						,m.f431_ind_impto_asumido	=	@IndImpuestoAsumidoObsequio
					FROM @Movimientos m
					INNER JOIN @LineItemDiscounts	AS	lid	ON	m.f431_nro_registro	=	lid.f431_nro_registro
					WHERE
						lid.item_discount_price	=	0
						AND
						lid.f432_vlr_uni	>	0

					INSERT INTO @tmpDescuento
					SELECT
						f431_nro_registro,
						f432_vlr_uni
					FROM @LineItemDiscounts
					WHERE 
						item_discount_price > 0	
						AND
						f432_vlr_uni > 0
				END
			END
		
			IF EXISTS (SELECT 1 FROM @Movimientos)
			BEGIN
				INSERT INTO @final(
					idDocumento,
					indicaParalelismo,
					descripcion,
					idOrden,
					json
				)
				SELECT 
					@idDocumento
					,@indicaParalelismo
					,@descripcion
					,@order	AS	idOrden
					,(
						SELECT
							[Pedidos]					=	(
								SELECT *
								FROM @Pedidos
								FOR JSON PATH
							)
							,[Movto_Pedidos_comercial]	=	(
								SELECT *
								FROM @Movimientos
								FOR JSON PATH
							)
							,[Descuentos]				=	(
								SELECT 
									f431_nro_registro	=	[row]
									,f432_vlr_uni		=	amount
								FROM @tmpDescuento
								FOR JSON PATH
							)
						FOR JSON PATH
						,WITHOUT_ARRAY_WRAPPER
					);
			END
			DELETE @Pedidos
			DELETE @Movimientos
			DELETE @ShippingLines
			DELETE @tmpDescuento
			
			SET @counter = @counter + 1;
		END TRY
		BEGIN CATCH
			SELECT
				CAST(1 AS BIT)						AS	indicaError
				,CONCAT('Error: ', ERROR_MESSAGE())	AS	descripcionError

			DELETE @Pedidos
			DELETE @Movimientos
			DELETE @ShippingLines
			DELETE @tmpDescuento
			
			SET @counter = @counter + 1;
		END CATCH
	END
END TRY
BEGIN CATCH
	SELECT
		CAST(1 AS BIT)						AS	indicaError
		,CONCAT('Error: ', ERROR_MESSAGE())	AS	descripcionError
END CATCH

SELECT * FROM @final AS final_json;