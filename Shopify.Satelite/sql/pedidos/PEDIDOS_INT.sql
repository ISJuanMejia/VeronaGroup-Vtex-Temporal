/** THERMOS - CREACIÓN DE PEDIDOS **/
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
	DECLARE	@IdBodega					VARCHAR(5)		=	'BD024'
	DECLARE @NumDiasEntrega				INT				=	1
	DECLARE	@IdMotivoProducto			VARCHAR(2)		=	'01'
	DECLARE @IdMotivoObsequio			VARCHAR(2)		=	'03'
	DECLARE	@IdMotivoFlete				VARCHAR(2)		=	'01'
	DECLARE @ListaPrecioProducto		VARCHAR(3)		=	'004'	/*001 Cerrada, 004 abierta*/
	DECLARE @IdFlete					VARCHAR(20)		=	'1 111 1111 11'
	DECLARE @UnidadMedidaDefecto		VARCHAR(4)		=	'UND';
	DECLARE	@UnidadMedidaFlete			VARCHAR(4)		=	'UND'
	DECLARE @ListaPrecioFlete			VARCHAR(3)		=	'999'
	DECLARE @IdClientePredeterminado	VARCHAR(40)		=	'222222222222'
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
		, f122_id_unidad			VARCHAR(4)
	)

	INSERT INTO @UnidadItems
	EXEC('
		SELECT DISTINCT 
			f121_id_barras_principal
			, f122_id_unidad
		FROM OPENROWSET(
			''SQLNCLI''
			, ''' + @conexion + '''
			, ''
			SELECT
				f121_id_barras_principal
				, f122_id_unidad
			FROM '+@base_datos+'.dbo.t121_mc_items_extensiones
			LEFT JOIN '+@base_datos+'.dbo.t122_mc_items_unidades ON f121_rowid_item = f122_rowid_item''
		)'
	)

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
	SELECT
		id_orden
		,orden_obj
	FROM	ordenes 
	LEFT JOIN	@OrdenesCreadas	AS	oc	ON	oc.f430_num_docto_referencia	=	REPLACE(id_orden, '"', '')
	WHERE
		id_estado			=	2
		AND
		intentos			<=	3 
		AND 
		oc.f430_num_docto_referencia	IS NULL 
	/*
		AND 
		id_orden	=	'Thm-1238'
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

		/*	Encabezado	*/
		INSERT INTO @Pedidos
		SELECT
			FORMAT(
				GETDATE()
				, 'yyyyMMdd'
			)						AS	f430_id_fecha
			,@IdTercero				AS	f430_id_tercero_fact
			,@IdSucursal			AS	f430_id_sucursal_fact
			,@IdTercero				AS	f430_id_tercero_rem
			,@IdSucursal			AS	f430_id_sucursal_rem
			,@TipoClienteFactura	AS	f430_id_tipo_cli_fact
			,FORMAT(
				DATEADD(
					DAY
					, @NumDiasEntrega
					, GETDATE()
				)
				, 'yyyyMMdd'
			)						AS	f430_fecha_entrega
			,@NumDiasEntrega		AS	f430_num_dias_entrega
			,@order					AS	f430_num_docto_referencia
			,''						AS	f430_referencia
			,@order					AS	f430_notas

		/*	Movimiento	*/
		INSERT INTO @Movimientos
		SELECT
			JSON_VALUE(
				LineItems.value
				, '$.id'
			)						AS	id_movimiento
			,ROW_NUMBER() OVER (
				ORDER BY (
					JSON_VALUE(LineItems.value, '$.id')
				)
			)						AS	f431_nro_registro
			,ISNULL(
				v.sku_erp
				,''
			)						AS	f431_codigo_barras
			,@IdBodega				AS	f431_id_bodega
			,CASE
				WHEN 
					NOT EXISTS (
						SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations')
					)
					THEN @IdMotivoProducto
				WHEN 
					EXISTS (
						SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations')
					)
					THEN (
						SELECT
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
								) = 0 THEN @IdMotivoObsequio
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
								) != 0 THEN @IdMotivoProducto
							END
						FROM OPENJSON(LineItems.value, '$.discount_allocations') as da
					)
			END	AS	f431_id_motivo
			,CASE
				WHEN NOT EXISTS (SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations'))
					THEN 0
				WHEN EXISTS (SELECT * FROM OPENJSON(LineItems.value, '$.discount_allocations'))
					THEN (
						SELECT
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
			END	AS	f431_ind_obsequio
			,FORMAT(
				DATEADD(
					DAY
					, @NumDiasEntrega
					, GETDATE()
				)
				, 'yyyyMMdd'
			)						AS	f431_fecha_entrega
			,@NumDiasEntrega		AS	f431_num_dias_entrega
			,@ListaPrecioProducto	AS	f431_id_lista_precio
			,ISNULL(
				TRIM(f122_id_unidad)
				,@UnidadMedidaDefecto
			)						AS	f431_id_unidad_medida
			,JSON_VALUE(
				LineItems.value
				, '$.quantity'
			)						AS	f431_cant_pedida_base
			,JSON_VALUE(
				LineItems.value
				, '$.price'
			)						AS	f431_precio_unitario
			,
			CASE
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
						SELECT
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
			END	AS	f431_ind_impto_asumido
		FROM	OPENJSON(@json, '$.line_items')	AS	LineItems
		LEFT JOIN	variantes			AS	v	ON	v.id_variante				=	JSON_VALUE(LineItems.value, '$.variant_id')
		LEFT JOIN	@UnidadItems	AS	ui	ON	ui.f121_id_barras_principal =	v.sku_erp
		ORDER BY	JSON_VALUE(LineItems.value, '$.id')

		UPDATE 
			Inv
		SET Inv.sincronizado = 0
		FROM 
			Inventarios Inv
		INNER JOIN
			variantes v ON Inv.sku_erp = v.sku_erp
		INNER JOIN 
			OPENJSON(@json, '$.line_items') AS LineItems 
				ON v.id_variante = JSON_VALUE(LineItems.value, '$.variant_id');

		
		/*	valida si tiene envio	*/
		INSERT INTO @ShippingLines
		SELECT
			JSON_VALUE(
				sl.value
				, '$.price'
			)	AS	amount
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
				0						AS	id_movimiento
				,0					    AS	f431_nro_registro
				,@IdFlete			    AS	f431_codigo_barras
				,@IdBodega			    AS	f431_id_bodega
				,@IdMotivoFlete		    AS	f431_id_motivo
				,@IndObsequio		    AS	f431_ind_obsequio
				,FORMAT(
					DATEADD(
						DAY
						, @NumDiasEntrega
						, GETDATE()
					)
					, 'yyyyMMdd'
				)					    AS	f431_fecha_entrega
				,@NumDiasEntrega	    AS	f431_num_dias_entrega
				,@ListaPrecioFlete	    AS	f431_id_lista_precio
				,@UnidadMedidaFlete	    AS	f431_id_unidad_medida
				,1					    AS	f431_cant_pedida_base
				,CAST(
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
				)					    AS	f431_precio_unitario
				,@IndImpuestoAsumidoProducto	AS	f431_ind_impto_asumido
			FROM OPENJSON(@json, '$.shipping_lines')	AS	sl
		END

		/*	Valida el descuento	*/
        IF EXISTS (SELECT value FROM OPENJSON(@json,'$.discount_applications'))
        BEGIN
			DECLARE	@DescuentosTemp	TABLE(
				discount_applications NVARCHAR(MAX)
				,[value] nvarchar(5)
				,[name] varchar(10)
				,[target_type] varchar(50)
				,[value_type] varchar(50)
				,[json] NVARCHAR(MAX)
			)

			DELETE @DescuentosTemp
		
			INSERT INTO @DescuentosTemp
            SELECT 
                * 
                ,@json AS json
		    FROM OPENJSON(@json) WITH (
			    discount_applications NVARCHAR(MAX) '$.discount_applications[0].type'
                ,[value] nvarchar(5)                '$.discount_applications[0].value'
                ,[name] varchar(10)                 '$.name'
                ,[target_type] varchar(50)          '$.discount_applications[0].target_type'
                ,[value_type] varchar(50)           '$.discount_applications[0].value_type'
		    ) AS c1

            /*  Valida descuento por línea  */
            IF EXISTS (SELECT TOP 1 target_type FROM @Descuentostemp WHERE target_type='line_item')
            BEGIN
				DECLARE	@LineItemDiscounts	TABLE(
					f431_nro_registro	VARCHAR(50)
					,f432_vlr_uni		FLOAT
					,item_discount_price FLOAT
				)

				DELETE @LineItemDiscounts

				INSERT INTO @LineItemDiscounts
				SELECT
					m.f431_nro_registro												as f431_nro_registro,
					convert(money,JSON_VALUE(Discount.value, '$.amount'))/convert(money,JSON_VALUE(LineItems.value, '$.quantity'))	as f432_vlr_uni,
					convert(money,JSON_VALUE(LineItems.value, '$.price')) - convert(money,JSON_VALUE(Discount.value, '$.amount'))	as item_discount_price 
				FROM @Movimientos AS m
				LEFT JOIN OPENJSON(@json, '$.line_items') AS LineItems ON JSON_VALUE(LineItems.value, '$.id') = m.id_movimiento
				CROSS APPLY OPENJSON(LineItems.value, '$.discount_allocations') AS Discount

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
							[row]	AS	f431_nro_registro
							,amount	AS	f432_vlr_uni
						FROM @tmpDescuento
						FOR JSON PATH
					)
				FOR JSON PATH
				,WITHOUT_ARRAY_WRAPPER
			);

		DELETE @Pedidos
		DELETE @Movimientos
		DELETE @ShippingLines
		DELETE @tmpDescuento
		
		SET @counter = @counter + 1;
	END
END TRY
BEGIN CATCH
	SELECT
		CAST(1 AS BIT)						AS	indicaError
		,CONCAT('Error: ', ERROR_MESSAGE())	AS	descripcionError
END CATCH

SELECT * FROM @final AS final_json;