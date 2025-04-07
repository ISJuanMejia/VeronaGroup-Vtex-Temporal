/** THERMOS - CREACIÓN DE PEDIDOS **/
SET XACT_ABORT ON;

IF OBJECT_ID('tempdb..#thm_Pedidos')				IS NOT NULL DROP TABLE #thm_Pedidos;
IF OBJECT_ID('tempdb..#thm_Descuentos')				IS NOT NULL DROP TABLE #thm_Descuentos;
IF OBJECT_ID('tempdb..#thm_Movimientos')			IS NOT NULL DROP TABLE #thm_Movimientos;
IF OBJECT_ID('tempdb..#thm_TmpDescuento')			IS NOT NULL DROP TABLE #thm_TmpDescuento;
IF OBJECT_ID('tempdb..#thm_Descuentostemp')			IS NOT NULL DROP TABLE #thm_Descuentostemp;
IF OBJECT_ID('tempdb..#thm_Shipping_Lines')			IS NOT NULL DROP TABLE #thm_Shipping_Lines;
IF OBJECT_ID('tempdb..##thm_PreciosErp')		IS NOT NULL DROP TABLE ##thm_PreciosErp;
IF OBJECT_ID('tempdb..##thm_UnidadItems')		IS NOT NULL DROP TABLE ##thm_UnidadItems;
IF OBJECT_ID('tempdb..##thm_OrdenesCreadas')	IS NOT NULL DROP TABLE ##thm_OrdenesCreadas;

BEGIN TRY
	DECLARE	@final			TABLE	(
		idDocumento			INT
		,indicaParalelismo	BIT
		,descripcion		VARCHAR(100)
		,idOrden			VARCHAR(50)
		,json VARCHAR(MAX)
	)
	DECLARE @tmpDescuento	TABLE ( 
		[row]	int
		,amount	nvarchar(20)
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
	DECLARE @conexion					NVARCHAR(MAX)	=	(SELECT TOP 1 cadena_conexion FROM Conexiones WHERE id = 2)
	DECLARE @base_datos					NVARCHAR(MAX)	=	(SELECT TOP 1 base_datos FROM Conexiones WHERE id = 2)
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
	DECLARE @IdClientePredeterminado	VARCHAR(40)		=	'99999999'
    DECLARE @IndObsequio                INT             =   0   
    DECLARE @IndImpuestoAsumidoProducto INT             =   0
	DECLARE @IndImpuestoAsumidoObsequio INT             =   1
	
	EXEC('
		SELECT DISTINCT 
			f430_referencia 
		INTO ##thm_OrdenesCreadas
		FROM OPENROWSET(
			''SQLNCLI''
			, ''' + @conexion + '''
			, ''
				SELECT * 
				FROM ' + @base_datos + '.dbo.t430_cm_pv_docto 
				WHERE
					f430_ind_estado != 9 
					AND 
					f430_id_cia = 1''
		)'
	)

	EXEC('
		SELECT DISTINCT 
			f121_id_barras_principal
			, f122_id_unidad 
		INTO ##thm_UnidadItems
		FROM OPENROWSET(
			''SQLNCLI''
			, ''' + @conexion + '''
			, ''
			SELECT *
			FROM '+@base_datos+'.dbo.t121_mc_items_extensiones
			LEFT JOIN '+@base_datos+'.dbo.t122_mc_items_unidades ON f121_rowid_item = f122_rowid_item''
		)'
	)

	SELECT
		id_orden
		, orden_obj
	INTO	#thm_Ordenes
	FROM	ordenes 
	LEFT JOIN	##thm_OrdenesCreadas	AS	oc	ON	oc.f430_referencia	=	REPLACE(id_orden, '"', '')
	WHERE
		id_estado			=	2
		AND
		intentos			<=	3 
		AND 
		oc.f430_referencia	IS NULL 
/*		AND 
		id_orden			=	'#9999';*/
 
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
			FROM ##thm_OrdenesCreadas	AS	oc
			WHERE 
				oc.f430_referencia	=	REPLACE(id_orden, '"', '')
		);
	SET 
		@total	=	(SELECT COUNT(*) FROM #thm_Ordenes);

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
				FROM #thm_Ordenes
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
							JSON_VALUE(
								@json
								, '$.billing_address.company'
							)
							, '-'
							, ''
						) AS DECIMAL(30,0)
					) IS NOT NULL 
					THEN JSON_VALUE(@json, '$.billing_address.company')
				WHEN 
					TRY_CAST(
						REPLACE(
							JSON_VALUE(
								@json
								, '$.customer.default_address.company'
							)
							, '-'
							, ''
						) AS DECIMAL(30,0)
					) IS NOT NULL 
					THEN JSON_VALUE(@json, '$.customer.default_address.company')
				ELSE @IdClientePredeterminado
			END;

		/*	Encabezado	*/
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
			,@order					AS	f430_referencia
			,@order					AS	f430_notas
		INTO	#thm_Pedidos

		/*	Movimiento	*/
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
		INTO	#thm_Movimientos
		FROM	OPENJSON(@json, '$.line_items')	AS	LineItems
		LEFT JOIN	variantes			AS	v	ON	v.id_variante				=	JSON_VALUE(LineItems.value, '$.variant_id')
		LEFT JOIN	##thm_UnidadItems	AS	ui	ON	ui.f121_id_barras_principal =	v.sku_erp
		ORDER BY	JSON_VALUE(LineItems.value, '$.id')

		/*	valida si tiene envio	*/
		SELECT
			JSON_VALUE(
				sl.value
				, '$.price'
			)	AS	amount
		INTO #thm_Shipping_Lines
		FROM OPENJSON(@json,'$.shipping_lines')	AS	sl

		IF EXISTS (
			SELECT	
				amount
			FROM	#thm_Shipping_lines 
			WHERE	
				amount	!=	'0.00'
				AND 
				amount  !=	'0'
				AND
				amount  IS NOT NULL
		)
		BEGIN
			INSERT INTO	#thm_Movimientos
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
            SELECT 
                * 
                ,@json AS json
		    INTO #thm_Descuentostemp
		    FROM OPENJSON(@json) WITH (
			    discount_applications NVARCHAR(MAX) '$.discount_applications[0].type'
                ,[value] nvarchar(5)                '$.discount_applications[0].value'
                ,[name] varchar(10)                 '$.name'
                ,[target_type] varchar(50)          '$.discount_applications[0].target_type'
                ,[value_type] varchar(50)           '$.discount_applications[0].value_type'
		    ) AS c1

            /*  Valida descuento por línea  */
            IF EXISTS (SELECT TOP 1 target_type FROM #thm_Descuentostemp WHERE target_type='line_item')
            BEGIN
				IF OBJECT_ID('tempdb..#thm_line_item_discounts') IS NOT NULL DROP TABLE #thm_line_item_discounts;
				SELECT
					m.f431_nro_registro												as f431_nro_registro,
					convert(money,JSON_VALUE(Discount.value, '$.amount'))/convert(money,JSON_VALUE(LineItems.value, '$.quantity'))	as f432_vlr_uni,
					convert(money,JSON_VALUE(LineItems.value, '$.price')) - convert(money,JSON_VALUE(Discount.value, '$.amount'))	as item_discount_price 
					INTO #thm_line_item_discounts
				FROM #thm_Movimientos AS m
				LEFT JOIN OPENJSON(@json, '$.line_items') AS LineItems ON JSON_VALUE(LineItems.value, '$.id') = m.id_movimiento
				CROSS APPLY OPENJSON(LineItems.value, '$.discount_allocations') AS Discount

                INSERT INTO @tmpDescuento
                SELECT
                    f431_nro_registro,
					f432_vlr_uni
				FROM #thm_line_item_discounts
				WHERE 
					item_discount_price > 0	
					AND
					f432_vlr_uni > 0

				IF OBJECT_ID('tempdb..#thm_line_item_discounts') IS NOT NULL DROP TABLE #thm_line_item_discounts;
            END
        END

		/*	Validar metodos de pago	*/

/*		SELECT TOP 1
			@paymentType	=	[value]
			,@paymentValue	=	
				CASE 
					WHEN	value	=	'Sistecredito'				THEN	'003'
					WHEN	value	=	'Addi Payment'				THEN	'004'
					WHEN	value	=	'Wompi'						THEN	'006'
					WHEN	value	=	'Checkout Mercado Pago' 
							OR
							value	=	'Mercado Pago Checkout Pro'	THEN	'007'
					ELSE '001' 
				END
			FROM OPENJSON(@json, '$.payment_gateway_names')	AS	payment
			WHERE 
				[value]	!=	'gift_card'
			ORDER BY [key] desc
*/

    	/*  valida el descuento */

/*		DECLARE @NumItems INT
        SET @NumItems = (SELECT COUNT(*) FROM OPENJSON(@json,'$.line_items'))
        DECLARE @NumMvt INT
        SET @NumMvt = 0
        DECLARE @IndexDesc INT 
        DECLARE @Descuento NVARCHAR(100)
        DECLARE @typediscount NVARCHAR(100)
        DECLARE @amount NVARCHAR(100)
*/

/*      CREATE TABLE #thm_Descuentos
        (
            f430_consec_docto   NVARCHAR(100)
            ,f431_nro_registro  NVARCHAR(100)
            ,f432_tasa          NVARCHAR(100)
            ,f432_vlr_uni       NVARCHAR(100)
        )
*/

/*      WHILE @NumItems >  @NumMvt
        BEGIN
            IF (
                JSON_VALUE(
                    @json
                    , '$.line_items['+CONVERT(VARCHAR,@NumMvt)+'].discount_allocations[0].amount'
                )   <>  '0.00'
            )
            BEGIN
                SET
                    @IndexDesc  =   (
                        SELECT
                            JSON_VALUE(
                                @json
                                , '$.line_items['+CONVERT(VARCHAR,@NumMvt)+'].discount_allocations[0].discount_application_index'
                            )
                    )
                SET
                    @Descuento  =   (
                        SELECT
                            JSON_VALUE(
                                @json
                                , '$.discount_applications['+CONVERT(VARCHAR,@IndexDesc)+'].value'
                            )
                    )
                SET 
                    @typediscount   =   (
                        SELECT
                            JSON_VALUE(
                                @json
                                    , '$.discount_applications['+CONVERT(VARCHAR,@IndexDesc)+'].value_type'
                                )
                        )
                SET
                    @amount =   (
                        SELECT
                            JSON_VALUE(
                                @json
                                , '$.line_items['+CONVERT(VARCHAR,@NumMvt)+'].discount_allocations[0].amount'
                            )
                    )
                INSERT INTO @tmpDescuento
                SELECT
                    '1'         AS  f430_consec_docto
                    ,@NumMvt +1 AS  f431_nro_registro
                    ,CASE 
                        WHEN
                            @typediscount   =   'percentage'
                            THEN    @Descuento
                        ELSE    '0'
                    END         AS  f432_tasa
                    ,CASE
                        WHEN 
                            @typediscount   =   'fixed_amount'
                            THEN    @amount
                        ELSE    '0'
                    END         AS  f432_vlr_uni
            END
            
            SET @NumMvt = @NumMvt + 1
        END
*/

/*      BEGIN
            INSERT INTO @tmpDescuento
		    SELECT
		        ROW_NUMBER() OVER (ORDER BY (JSON_VALUE(LineItems.value, '$.id')))													as f431_nro_registro
		        ,CASE
                    WHEN
                        JSON_VALUE(@json, '$.discount_applications[0].value_type')  =   'fixed_amount'
                        THEN    ''
                    ELSE
                        CAST(
                            FLOOR(
                                CAST(
                                    JSON_VALUE(
                                        @json
                                        , '$.discount_applications[0].value'
                                    )   AS  FLOAT
                                )
                            )   AS  INT
                        )
                END AS  f432_tasa
                ,CASE
                    WHEN 
                        JSON_VALUE(
                            @json
                            , '$.discount_applications[0].value_type'
                        )   =   'percentage'
                        THEN    ''
                    ELSE
                        CONVERT(
                            MONEY
                            ,JSON_VALUE(
                                Discount.value
                                , '$.amount'
                            )
                        )/CONVERT(
                            MONEY,
                            JSON_VALUE(
                                LineItems.value, 
                                '$.quantity'
                            )
                        )
                END AS  f432_vlr_uni
                ,CONVERT(
                    MONEY
                    ,JSON_VALUE(
                        Discount.value
                        , '$.amount'
                    )
                )/CONVERT(
                    MONEY
                    ,JSON_VALUE(LineItems.value, '$.quantity')
                )	AS  f432_vlr_uni
            FROM OPENJSON(@json, '$.line_items')    AS  LineItems
		    CROSS APPLY OPENJSON(LineItems.value, '$.discount_allocations') AS  Discount
		END
*/
/*		BEGIN
		    INSERT INTO @tmpDescuento
		    SELECT
		        ROW_NUMBER() OVER (
                    ORDER BY (
                        JSON_VALUE(
                            LineItems.value, '$.id'
                        )
                    )
                )   AS  f431_nro_registro
                ,CONVERT(
                    MONEY
                    ,JSON_VALUE(
                        Discount.value
                        , '$.amount'
                    )
                )/CONVERT(
                    MONEY
                    ,JSON_VALUE(
                        LineItems.value, 
                        '$.quantity'
                    )
                )   AS  f432_vlr_uni
            FROM OPENJSON(@json, '$.line_items')    AS  LineItems
            CROSS APPLY OPENJSON(LineItems.value, '$.discount_allocations') AS  Discount
		END
*/
	
        /*  Termina descuento   */
        /*  valida si el precio del ecommerce es diferente al del erp y si lo es lo toma como un descuento  */
/*      EXEC(
            'SELECT DISTINCT 
                f126_precio
                , f121_id_barras_principal 
            INTO ##thm_PreciosErp 
            FROM OPENROWSET(
                ''SQLNCLI''
                , ''' + @conexion + '''
                , ''
                    SELECT * 
                    FROM    t126_mc_items_precios 
                    INNER JOIN  t121_mc_items_extensiones   ON  f121_rowid  =   f126_rowid_item_ext WHERE f126_id_lista_precio = ''''001'''' ''
			)'
		);
		BEGIN
			INSERT INTO @tmpDescuento
			SELECT
				m.f431_nro_registro									AS	row
				,p.f126_precio - JSON_VALUE(li.value, '$.price')	AS	amount
			FROM  #thm_Movimientos m
			INNER JOIN ##thm_PreciosErp p ON m.f431_codigo_barras = p.f121_id_barras_principal
			INNER JOIN variantes v on v.sku_erp = m.f431_codigo_barras
			INNER JOIN OPENJSON(@json, '$.line_items') AS li ON v.id_variante = JSON_VALUE(li.value, '$.variant_id')
			WHERE  m.f431_codigo_barras IS NOT NULL and p.f126_precio - JSON_VALUE(li.value, '$.price') > 0;
*/		
/*			EXEC('
				SELECT DISTINCT 
					f126_precio
					,f121_id_barras_principal
					, f126_fecha_activacion
				INTO ##thm_PreciosErp 
				FROM OPENROWSET(
					''SQLNCLI''
					,''' + @conexion + '''
					,''
					SELECT * 
						FROM '+@base_datos + '.dbo.t126_mc_items_precios 
						INNER JOIN '+@base_datos +'.dbo.t121_mc_items_extensiones ON f121_rowid = f126_rowid_item_ext 
						WHERE f126_id_lista_precio = ''''18'''' ''
				)'
			);

			DECLARE @tmpPrecio TABLE (
				f126_precio					FLOAT
				,f121_id_barras_principal	NVARCHAR(100)
			)

			INSERT INTO @tmpPrecio
			SELECT
				f126_precio
				,f121_id_barras_principal
			FROM ##thm_PreciosErp prc 
			INNER JOIN #thm_Movimientos	AS	mm	ON	mm.f431_codigo_barras	=	prc.f121_id_barras_principal 
			WHERE
				prc.f121_id_barras_principal	=	mm.f431_codigo_barras
				AND
				mm.f431_codigo_barras IS NOT NULL
				AND 
				f431_id_motivo					=	@IdMotivoProducto
			ORDER BY f126_fecha_activacion DESC

			INSERT INTO @tmpDescuento
			SELECT
				m.f431_nro_registro
				,pe.f126_precio - JSON_VALUE(li.value, '$.price') as amount
			FROM  #thm_Movimientos m
			LEFT JOIN (
				SELECT 
					*,
					ROW_NUMBER() OVER (
						PARTITION BY f121_id_barras_principal 
						ORDER BY f126_fecha_activacion DESC
					) AS rn
				FROM ##thm_PreciosErp
			)	AS	pe	ON	pe.f121_id_barras_principal	=	m.f431_codigo_barras 
							AND
							pe.rn	=	1
			INNER JOIN variantes	AS	v	ON	v.sku_erp	=	m.f431_codigo_barras
			INNER JOIN OPENJSON(@json, '$line_items')	AS	li	ON	v.id_variante	=	JSON_VALUE(li.value, '$.variant_id')
			WHERE 
				f431_id_motivo	=	@IdMotivoProducto
				AND
				pe.f126_precio - JSON_VALUE(li.value, '$.price')	>	0
		END
*/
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
						FROM #thm_Pedidos
						FOR JSON PATH
					)
					,[Movto_Pedidos_comercial]	=	(
						SELECT *
						FROM #thm_Movimientos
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

		DELETE @tmpDescuento
		
		IF OBJECT_ID('tempdb..#thm_Pedidos')			IS NOT NULL DROP TABLE #thm_Pedidos;
		IF OBJECT_ID('tempdb..#thm_Descuentos')			IS NOT NULL DROP TABLE #thm_Descuentos;
		IF OBJECT_ID('tempdb..#thm_Movimientos')		IS NOT NULL DROP TABLE #thm_Movimientos;
		IF OBJECT_ID('tempdb..#thm_TmpDescuento')		IS NOT NULL DROP TABLE #thm_TmpDescuento;
		IF OBJECT_ID('tempdb..#thm_Descuentostemp')		IS NOT NULL DROP TABLE #thm_Descuentostemp;
		IF OBJECT_ID('tempdb..#thm_Shipping_Lines')		IS NOT NULL DROP TABLE #thm_Shipping_Lines;
		IF OBJECT_ID('tempdb..##thm_PreciosErp')		IS NOT NULL DROP TABLE ##thm_PreciosErp;
		IF OBJECT_ID('tempdb..##thm_OrdenesCreadas')	IS NOT NULL DROP TABLE ##thm_OrdenesCreadas;
		
		SET @counter = @counter + 1;
	END
END TRY
BEGIN CATCH
	SELECT
		CAST(1 AS BIT)						AS	indicaError
		,CONCAT('Error: ', ERROR_MESSAGE())	AS	descripcionError
	GOTO Cleanup;
END CATCH
CLEANUP:
BEGIN
	IF OBJECT_ID('tempdb..#thm_Pedidos')					IS NOT NULL DROP TABLE #thm_Pedidos;
	IF OBJECT_ID('tempdb..#thm_Ordenes')					IS NOT NULL DROP TABLE #thm_Ordenes;
	IF OBJECT_ID('tempdb..#thm_Descuentos')					IS NOT NULL DROP TABLE #thm_Descuentos;
	IF OBJECT_ID('tempdb..#thm_Movimientos')				IS NOT NULL DROP TABLE #thm_Movimientos;
	IF OBJECT_ID('tempdb..#thm_TmpDescuento')				IS NOT NULL DROP TABLE #thm_TmpDescuento;
	IF OBJECT_ID('tempdb..#thm_Descuentostemp')				IS NOT NULL DROP TABLE #thm_Descuentostemp;
	IF OBJECT_ID('tempdb..#thm_Shipping_Lines')				IS NOT NULL DROP TABLE #thm_Shipping_Lines;
	IF OBJECT_ID('tempdb..##thm_PreciosErp')				IS NOT NULL DROP TABLE ##thm_PreciosErp;
	IF OBJECT_ID('tempdb..##thm_UnidadItems')				IS NOT NULL DROP TABLE ##thm_UnidadItems;
	IF OBJECT_ID('tempdb..##thm_OrdenesCreadas')			IS NOT NULL DROP TABLE ##thm_OrdenesCreadas;
END

SELECT * FROM @final AS final_json;