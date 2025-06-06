/*  THERMOS    -   COORDINADORA */

/*  Configuración de parametros */

    /*
        *   GENERAL
    */
    DECLARE @batch_size         INT             =   5; --  *   ->  Cuantas guias se traen por petición
    DECLARE @fecha              VARCHAR(10)     =   FORMAT(GETDATE(), 'yyyy-MM-dd')
    DECLARE @valor_declarado    INT             =   30000;
    /*
        *   Declara una variable para especificar el tipo de código de cuenta para el envío:
        *       1   ->   Cuenta corriente
        *       2   ->   Acuerdo semanal
        *       3   ->   Flete pago
    */
    DECLARE @codigo_cuenta      INT             =   1;
    /*
        *   Declara una variable para especificar el tipo de código de producto para el envío:
        *       0   ->  Auto, se determina automaticamente a partir del detalle de la guia
        *       1   ->  Mercancia
        *       2   ->  Paquetes de 1-2 Kg
        *       3   ->  Documentos
        *       6   ->  Paquetes de 3-5 Kg
    */
    DECLARE @codigo_producto    INT             =   6;
    /*
        *   Declara una variable para especificar el tipo de nivel de servicio para el envío:
        *       1   ->  Estándar
        *       2   ->  Express
        *       3   ->  Programado
    */
    DECLARE @nivel_servicio     INT             =   1;
    DECLARE @contenido          VARCHAR(255)    =   'confecciones';
    DECLARE @observaciones      VARCHAR(255)    =   'Pedido del ERP Siesa';
    /*
        *   Declara una variable para especificar el estado para la generación de la guía:
        *       PENDIENTE   ->  Se registra la guia, no se genera el codigo remision ni se genera el PDF.
        *       IMPRESO     ->  Se registra la guia, se genera el codigo remision y el PDF.
    */
    DECLARE @estado             VARCHAR(10)     =   'IMPRESO';
    DECLARE @usuario            VARCHAR(255)    =   'thermos.ws';
    DECLARE @clave              VARCHAR(255)    =   'dcb6f5a49a1fc495015a0864c4287da94c5ace22316115dde1efc0b1d7750e9e';

    /*
        *   REMITENTE
    */
    DECLARE @id_cliente             INT             =   28389;
    DECLARE @id_remitente           INT             =   0;
    DECLARE @nit_remitente          VARCHAR(10)     =   '900363191';
    DECLARE @nombre_remitente       VARCHAR(255)    =   'Thermos S.A.S. CEDI Funza';
    DECLARE @direccion_remitente    VARCHAR(255)    =   'Via Funza - Siberia KM 3.3 Parque industrial Santa Lucia - Bodega 16A';
    DECLARE @telefono_remitente     VARCHAR(15)     =   '3134079526';
    DECLARE @ciudad_remitente       VARCHAR(255)    =   '25286000'; -- * Funza (Cundinamarca)

    /*
        *   DESTINATARIO
    */
    DECLARE @div_destinatario                       VARCHAR(255)    =   '01';

    /*
        *   DETALLE GUÍA
    */
    DECLARE @ubl        INT =   0;
    DECLARE @alto       INT =   4;
    DECLARE @ancho      INT =   50;
    DECLARE @largo      INT =   50;
    DECLARE @peso       INT =   3;
    DECLARE @unidades   INT =   1;


DECLARE @ciudades_ordenes TABLE (
    id_orden                VARCHAR(10)
    ,orden_obj              VARCHAR(MAX)
    ,ciudad_destinatario    VARCHAR(8)
);

INSERT INTO @ciudades_ordenes
SELECT TOP (@batch_size)
    id_orden
    ,orden_obj
    ,ciudad_destinatario = (
        SELECT TOP 1 
            f013_id_depto + f013_id + '000'
        FROM locaciones_erp
        WHERE
            dbo.fn_RemoveAccentMarks(LOWER(f011_descripcion)) = dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.customer.default_address.country')))
            AND 
            (
                dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion)) = dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.customer.default_address.province')))
                AND 
                dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion)) = dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.customer.default_address.city'))) 
                OR	
                (
                    dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.customer.default_address.province'))) LIKE '%bogota%' 
                    AND 
                    dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion)) LIKE '%bogota%'
                )
                OR	(
                    dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.customer.default_address.province'))) LIKE '%bolivar%'
                    AND
                    dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion)) LIKE '%cartagena%'
                )
            )
    )
FROM ordenes AS o
WHERE
    o.id_estado =   4
    AND
    o.intentos  <   3
ORDER BY o.id DESC;

UPDATE o
SET o.intentos  =   4
FROM ordenes    AS  o
INNER JOIN @ciudades_ordenes    AS  co ON   o.id_orden  =   co.id_orden
WHERE   co.ciudad_destinatario  IS NULL;

WITH XMLNAMESPACES (
    'http://schemas.xmlsoap.org/soap/envelope/'                     AS  soapenv,
    'http://schemas.xmlsoap.org/soap/encoding/'                     AS  soapenc,
    -- TODO actualizar url a ambiente deproducción ↓↓↓
    'https://sandbox.coordinadora.com/agw/ws/guias/1.6/server.php'  AS  ser, 
    -- TODO actualizar url a ambiente deproducción ↑↑↑
    'http://www.w3.org/2001/XMLSchema-instance'                     AS  xsi,
    'http://www.w3.org/2001/XMLSchema'                              AS  xsd
)
SELECT TOP (@batch_size)
    o.id_orden,
    (
        SELECT 
            '' AS [soapenv:Header],
            (
                SELECT
			    (
                    SELECT 
                        [@xsi:type]                 =   'ser:Agw_typeGenerarGuiaIn'
                        ,[codigo_remision]          =   ''  -- TODO Verificar
                        ,[fecha]                    =   @fecha
                        ,[id_cliente]               =   @id_cliente
                        ,[id_remitente]             =   0
                        ,[nit_remitente]            =   @nit_remitente
                        ,[nombre_remitente]         =   @nombre_remitente
                        ,[direccion_remitente]      =   @direccion_remitente
                        ,[telefono_remitente]       =   @telefono_remitente
                        ,[ciudad_remitente]         =   @ciudad_remitente
                        ,[nit_destinatario]         =   JSON_VALUE(o.orden_obj, '$.customer.default_address.company')
                        ,[div_destinatario]         =   @div_destinatario
                        ,[nombre_destinatario]      =   JSON_VALUE(o.orden_obj, '$.customer.default_address.name')
                        ,[direccion_destinatario]   =
                            CONCAT(
                                JSON_VALUE(o.orden_obj, '$.customer.default_address.address1')
                                ,' '
                                ,JSON_VALUE(o.orden_obj, '$.customer.default_address.address2')
                            )
                        ,[ciudad_destinatario]      =   o.ciudad_destinatario
                        ,[telefono_destinatario]    =   
                            REPLACE(
                                JSON_VALUE(o.orden_obj, '$.customer.default_address.phone')
                                ,'+57'
                                ,''
                            )
                        ,[valor_declarado]          =   @valor_declarado
                        ,[codigo_cuenta]            =   @codigo_cuenta
                        ,[codigo_producto]          =   @codigo_producto
                        ,[nivel_servicio]           =   @nivel_servicio
                        ,[linea]                    =   ''
                        ,[contenido]                =   @contenido
                        ,[referencia]               =   CONCAT('Pedido ', JSON_VALUE(o.orden_obj, '$.name'))
                        ,[observaciones]            =   @observaciones 
                        ,[estado]                   =   @estado
                        ,[detalle]                  =   
                            (
                                SELECT 
                                    (
                                        SELECT 
                                            [ubl]       =   @ubl
                                            ,[alto]     =   @alto
                                            ,[ancho]    =   @ancho
                                            ,[largo]    =   @largo
                                            ,[peso]     =   @peso
                                            ,[unidades] =   @unidades
                                        FOR XML PATH('item')
                                        , TYPE
                                    )
                            )
                        ,[cuenta_contable]          =   ''
                        ,[centro_costos]            =   ''
                        ,
                            (
                                SELECT
                                    [@xsi:type]             =   'soapenc:Array'
                                    ,[@soapenc:arrayType]   =   'ser:Agw_typeGuiaDetalleRecaudo[]'
                                FOR XML PATH('recaudos')
                                ,TYPE
                            )
                        ,[margen_izquierdo]         =   ''
                        ,[margen_superior]          =   ''
                        ,[id_rotulo]                =   ''
                        ,[usuario_vmi]              =   ''
                        ,[formato_impresion]        =   ''
                        ,[atributo1_nombre]         =   ''
                        ,atributo1_valor            =   ''
                        ,
                            (
                                SELECT
                                    [@xsi:type] =   'ns1:ArrayOfAgw_typeNotificaciones'
                                FOR XML PATH('notificaciones')
                                ,TYPE
                            )
                        ,
                            (
                                SELECT
                                    [@xsi:type] =   'ns1:Agw_typeAtributosRetorno'
                                FOR XML PATH('atributos_retorno')
                                ,TYPE
                            )
                        ,[nro_doc_radicados]        =   ''
                        ,[nro_sobre]                =   ''
                        ,[usuario]                  =   @usuario
                        ,[clave]                    =   @clave
                    FOR XML PATH('p')
                    ,TYPE
                )
            FOR XML PATH('ser:Guias_generarGuia')
            ,TYPE
        ) AS [soapenv:Body]
    FOR XML PATH('soapenv:Envelope')
    ,TYPE
) AS xml
FROM @ciudades_ordenes   AS  o
WHERE ciudad_destinatario IS NOT NULL