/** Thermos - Creación de Terceros **/
DECLARE	@json					NVARCHAR(MAX)	=	'';
DECLARE	@final					TABLE	(
									idDocumento			INT
									,indicaParalelismo	BIT
									,descripcion		VARCHAR(50)
									,idOrden			VARCHAR(50)
									,json VARCHAR(MAX)
								)
DECLARE @counter				INT				=	1;
DECLARE @total					INT;
DECLARE @order					VARCHAR(30)
DECLARE	@paisSiesa				NVARCHAR(3)
		,@dptoSiesa				NVARCHAR(3)
		,@ciudadSiesa			NVARCHAR(3);
DECLARE @idDocumento			INT				=	201416
		,@indicaParalelismo		BIT				=	1							/* Ingresar 1 si se desea que se realicen peticiones paralelas y 0 si se realizarán peticiones secuenciales */
		,@descripcionConector	VARCHAR(100)	=	'TERCERO_CLIENTE_INT'

/** Definición de variables globales **/
DECLARE @IdSucursal				NVARCHAR(3)	=	'WEB'
DECLARE @DefaultClientId		VARCHAR(30)	=	'901037498'
--DECLARE @SellerId				VARCHAR(30)	=	''

DECLARE @Tercero TABLE (
	F200_ID					NVARCHAR(15)
	,F200_NIT				NVARCHAR(25)
	,F200_ID_TIPO_IDENT		NVARCHAR(1)
	,F200_IND_TIPO_TERCERO	NVARCHAR(1)
	,F200_RAZON_SOCIAL		NVARCHAR(100)
	,F200_APELLIDO1			NVARCHAR(29)
	,F200_APELLIDO2			NVARCHAR(29)
	,F200_NOMBRES			NVARCHAR(40)
	,F015_CONTACTO			NVARCHAR(50)
	,F015_DIRECCION1		NVARCHAR(40)
	,F015_DIRECCION2		NVARCHAR(40)
	,F015_DIRECCION3		NVARCHAR(40)
	,F015_ID_PAIS			NVARCHAR(3)
	,F015_ID_DEPTO			NVARCHAR(3)
	,F015_ID_CIUDAD			NVARCHAR(3)
	,F015_TELEFONO			NVARCHAR(20)
	,F015_EMAIL				NVARCHAR(255)
	,F200_FECHA_NACIMIENTO	NVARCHAR(8)
	,F015_CELULAR			NVARCHAR(50)
)

DECLARE @Cliente TABLE (
	F201_ID_TERCERO				NVARCHAR(15)
	,F201_ID_SUCURSAL			NVARCHAR(3)
	,F201_DESCRIPCION_SUCURSAL	NVARCHAR(40)
	,F015_CONTACTO				NVARCHAR(50)
	,F015_DIRECCION1			NVARCHAR(40)
	,F015_DIRECCION2			NVARCHAR(40)
	,F015_DIRECCION3			NVARCHAR(40)
	,F015_ID_PAIS				NVARCHAR(3)
	,F015_ID_DEPTO				NVARCHAR(3)
	,F015_ID_CIUDAD				NVARCHAR(3)
	,F015_TELEFONO				NVARCHAR(20)
	,F015_EMAIL					NVARCHAR(255)
	,F201_FECHA_INGRESO			NVARCHAR(8)
	,f015_celular				NVARCHAR(50)
)

DECLARE	@Ordenes	TABLE(
		id_orden	VARCHAR(50)
		,orden_obj	VARCHAR(MAX)
	)

INSERT INTO @Ordenes
SELECT
	id_orden
	,orden_obj
FROM ordenes 
WHERE 
	id_estado	=	1
	AND
	intentos	<=	3


SET @total = (SELECT COUNT(*) FROM @Ordenes);

WHILE @counter <= @total
BEGIN
    SET @json = (
        SELECT orden_obj
        FROM (
            SELECT 
				orden_obj
				,ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS rn
            FROM @Ordenes
        ) AS temp
        WHERE rn = @counter
    );
 
	SELECT TOP 1
		@paisSiesa		=	ISNULL(f013_id_pais		,'169') 
		,@dptoSiesa		=	ISNULL(f013_id_depto	,'05')
		,@ciudadSiesa	=	ISNULL(f013_id			,'001') 
	FROM locaciones_erp 
	WHERE 
		dbo.fn_RemoveAccentMarks(LOWER(f011_descripcion))	=	dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(@json, '$.customer.default_address.country')))
		AND 
		(
			dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion))		=	dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(@json, '$.customer.default_address.province')))
			AND 
			dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion))	=	dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(@json, '$.customer.default_address.city'))) 
			OR (
				dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(@json, '$.customer.default_address.province')))	LIKE	'%bogota%' 
				AND 
				dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion))											LIKE	'%bogota%'
			)
			OR (
				dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(@json, '$.customer.default_address.province')))	LIKE	'%bolivar%' 
				AND 
				dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion))											LIKE	'%cartagena%'
			)
		);
 
	SELECT 
		@paisSiesa		=	ISNULL(@paisSiesa,		'169')
		,@dptoSiesa		=	ISNULL(@dptoSiesa,		'05')
		,@ciudadSiesa	=	ISNULL(@ciudadSiesa,	'001')

	SET @order=JSON_VALUE(@json, '$.name')
 
	DECLARE	@F200_ID			NVARCHAR(40)	= 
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
			ELSE @DefaultClientId
		END;

	SET @F200_ID = 
		CASE
			WHEN dbo.fn_KeepNumbersHyphen(@F200_ID) = '' THEN @DefaultClientId
			ELSE dbo.fn_KeepNumbersHyphen(@F200_ID)
		END;

	IF @F200_ID != @DefaultClientId
	BEGIN
		DECLARE 
			@TipoIdentificacion					CHAR(1)
			,@IndTipoTercero					CHAR(1);

		SET @TipoIdentificacion					=	
			CASE
				WHEN	dbo.fn_KeepNumbersHyphen(@F200_ID)	LIKE		'%-%'		THEN	'N'	/* Si contiene guion es NIT */
				ELSE	'C'																		/* Cualquier otro caso es Cédula */
			END;

		SET @IndTipoTercero						=
			CASE
				WHEN	dbo.fn_KeepNumbersHyphen(@F200_ID)	LIKE		'%-%'		THEN	'2'	/* Si contiene guion */
				WHEN	dbo.fn_KeepNumbersHyphen(@F200_ID)	=			''			THEN	'1'	/* Si está vacío */
				WHEN	dbo.fn_KeepNumbersHyphen(@F200_ID)	NOT LIKE	'%[^0-9]%'	THEN	'1'	/* Si solo contiene números */
				ELSE	'1'																		/* Cualquier otro caso (contiene caracteres no numéricos) */
			END;

		DECLARE	@F200_RAZON_SOCIAL	NVARCHAR(100)	=
			ISNULL(
				UPPER(
					dbo.fn_RemoveAccentMarks(
						ISNULL(
							NULLIF(
								JSON_VALUE(@json, '$.billing_address.name')
								, ''
							)
							,NULLIF(
								JSON_VALUE(@json, '$.customer.default_address.name')
								, ''
							)
						)
					)
				)
				, 'NO INGRESADO'
			)

		DECLARE	@F200_NOMBRE		NVARCHAR(40)	=
			ISNULL(
				NULLIF(
					UPPER(
						dbo.fn_RemoveAccentMarks(
							LEFT(
								ISNULL(
									NULLIF(
										JSON_VALUE(@json, '$.billing_address.first_name')
										, ''
									)
									,JSON_VALUE(@json, '$.customer.default_address.first_name')
								), 40
							)
						)
					)
					, ''
				)
				, 'NO INGRESADO'
			)

		DECLARE @F200_APELLIDO1		NVARCHAR(29)	=
			ISNULL(
				UPPER(
					dbo.fn_RemoveAccentMarks(
						LEFT(
							LTRIM(
								RTRIM(
									LEFT(
										ISNULL(
											NULLIF(
												JSON_VALUE(@json, '$.billing_address.last_name')
												, ''
											)
											,NULLIF(
												JSON_VALUE(@json, '$.customer.default_address.last_name')
												, ''
											)
										),
										CHARINDEX(
											' ',
											LTRIM(
												RTRIM(
													ISNULL(
														NULLIF(
															JSON_VALUE(@json, '$.billing_address.last_name')
															, ''
														)
														,NULLIF(
															JSON_VALUE(@json, '$.customer.default_address.last_name')
															, ''
														)
													)
												)
											) + ' '
										)
									)
								)
							), 29
						)
					)
				)
				, 'NO INGRESADO'
			)

		DECLARE @F200_APELLIDO2		NVARCHAR(40)	=
			UPPER(
				dbo.fn_RemoveAccentMarks(
					LEFT(
						LTRIM(
							SUBSTRING(
								LTRIM(
									RTRIM(
										ISNULL(
											NULLIF(
												JSON_VALUE(@json, '$.billing_address.last_name')
												, ''
											)
											,JSON_VALUE(@json, '$.customer.default_address.last_name')
										)
									)
								),
								CHARINDEX(
									' ',
									LTRIM(
										RTRIM(
											ISNULL(
												NULLIF(
													JSON_VALUE(@json, '$.billing_address.last_name')
													, ''
												)
												,JSON_VALUE(@json, '$.customer.default_address.last_name')
											)
										)
									) + ' '
								),
								LEN(
									ISNULL(
										NULLIF(
											JSON_VALUE(@json, '$.billing_address.last_name')
											, ''
										)
										,JSON_VALUE(@json, '$.customer.default_address.last_name')
									)
								) - CHARINDEX(
									' ',
									LTRIM(
										RTRIM(
											ISNULL(
												NULLIF(
													JSON_VALUE(@json, '$.billing_address.last_name')
													, ''
												)
												,JSON_VALUE(@json, '$.customer.default_address.last_name')
											)
										)
									)
								) + 1
							)
						), 29
					)
				)
			)

		DECLARE	@F015_DIRECCION1	NVARCHAR(40)	=
			ISNULL(
				UPPER(
					dbo.fn_RemoveAccentMarks(
						JSON_VALUE(@json, '$.customer.default_address.address1')
					)
				)
				, ''
			)

		DECLARE	@F015_DIRECCION2	NVARCHAR(40)	=	
			ISNULL(
				UPPER(
					dbo.fn_RemoveAccentMarks(
						JSON_VALUE(@json, '$.customer.default_address.address2')
					)
				)
				, ''
			)
		DECLARE	@F015_DIRECCION3	NVARCHAR(40)	=	
			ISNULL(
				UPPER(
					dbo.fn_RemoveAccentMarks(
						JSON_VALUE(@json, '$.customer.default_address.address3')
					)
				)
				, ''
			)

		DECLARE	@F015_TELEFONO		NVARCHAR(20)	=	
			REPLACE(
				JSON_VALUE(@json, '$.customer.default_address.phone')
				,'+57'
				,''
			)

		DECLARE	@F015_EMAIL			NVARCHAR(255)	=	
			dbo.fn_RemoveAccentMarks(
				JSON_VALUE(@json, '$.customer.email')
			)

		DECLARE	@FECHA				NVARCHAR(40)	=	
			REPLACE(
				CONVERT(
					varchar(10)
					,CAST(
						JSON_VALUE(@json, '$.customer.created_at')	AS	DATE
					)
				)
				, '-'
				, ''
			)
		
		DECLARE @NIT	VARCHAR(50)	=	@F200_ID;

		SET @F200_ID = 
			CASE 
				WHEN @TipoIdentificacion = 'N'
					THEN LEFT(@F200_ID, (CHARINDEX('-', @F200_ID) - 1))
				ELSE @F200_ID
			END;

	--	tercero
		INSERT INTO @Tercero
		SELECT
			F200_ID					=	LEFT(@F200_ID, 15)
			,F200_NIT				=	LEFT(@NIT, 25)
			,F200_ID_TIPO_IDENT		=	@TipoIdentificacion
			,F200_IND_TIPO_TERCERO	=	@IndTipoTercero	
			,F200_RAZON_SOCIAL		=	@F200_RAZON_SOCIAL
			,F200_APELLIDO1			=	@F200_APELLIDO1
			,F200_APELLIDO2			=	@F200_APELLIDO2
			,F200_NOMBRES			=	@F200_NOMBRE
			,F015_CONTACTO			=	LEFT(@F200_RAZON_SOCIAL, 50)
			,F015_DIRECCION1		=	@F015_DIRECCION1
			,F015_DIRECCION2		=	@F015_DIRECCION2
			,F015_DIRECCION3		=	@F015_DIRECCION3
			,F015_ID_PAIS			=	@paisSiesa
			,F015_ID_DEPTO			=	@dptoSiesa
			,F015_ID_CIUDAD			=	@ciudadSiesa
			,F015_TELEFONO			=	@F015_TELEFONO
			,F015_EMAIL				=	@F015_EMAIL
			,F200_FECHA_NACIMIENTO	=	@FECHA
			,F015_CELULAR			=	@F015_TELEFONO
	
	--	cliente
		INSERT INTO @Cliente
		SELECT
			F201_ID_TERCERO				=	@F200_ID
			,F201_ID_SUCURSAL			=	@IdSucursal
			,F201_DESCRIPCION_SUCURSAL	=	LEFT(@F200_RAZON_SOCIAL, 40)
			,F015_CONTACTO				=	LEFT(@F200_RAZON_SOCIAL, 50)
			,F015_DIRECCION1			=	@F015_DIRECCION1
			,F015_DIRECCION2			=	@F015_DIRECCION2
			,F015_DIRECCION3			=	@F015_DIRECCION3
			,F015_ID_PAIS				=	@paisSiesa
			,F015_ID_DEPTO				=	@dptoSiesa
			,F015_ID_CIUDAD				=	@ciudadSiesa
			,F015_TELEFONO				=	@F015_TELEFONO
			,F015_EMAIL					=	@F015_EMAIL
			,F201_FECHA_INGRESO			=	@FECHA
			,f015_celular				=	@F015_TELEFONO  
	
		INSERT INTO @final(
			idDocumento
			,descripcion
			,indicaParalelismo
			,idOrden
			,json
		)
		SELECT
			@idDocumento
			,@descripcionConector
			,@indicaParalelismo
			,@order	AS	idOrden
			,(
				SELECT 
					[Terceros]		=	(
						SELECT *
						FROM @Tercero
						FOR JSON PATH
						,INCLUDE_NULL_VALUES
					)
					,[Clientes]		=	(
						SELECT *
						FROM @Cliente
						FOR JSON PATH
						,INCLUDE_NULL_VALUES
					)
					,[ImptosyReten]	=	(
						SELECT 
							@F200_ID		AS	F_ID_TERCERO
							,@IdSucursal	AS	F_ID_SUCURSAL
						FOR JSON PATH
						,INCLUDE_NULL_VALUES
					)
				FOR JSON PATH
				,WITHOUT_ARRAY_WRAPPER
				,INCLUDE_NULL_VALUES
			);
	END
	ELSE
	BEGIN
		UPDATE ordenes
		SET id_estado = 2, intentos = 0
		WHERE id_orden = @order;
	END
	
	DELETE @Tercero
	DELETE @Cliente
	
	SET @counter = @counter + 1;
END
 
SELECT * from @final AS final_json;