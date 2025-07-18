/*  THERMOS    -   COORDINADORA
    ------------------------------------------------------------------------------
    DOCUMENTACIÓN DEL SCRIPT: Shopify_Coordinadora.sql
    ------------------------------------------------------------------------------
    Descripción:
        Este script SQL está diseñado para integrarse con el sistema de generación 
        de guías de Coordinadora desde una tienda Shopify. Permite obtener pedidos 
        listos para despacho, construir la información requerida y generar la 
        estructura XML necesaria para consumir el servicio web SOAP de Coordinadora.

    Secciones principales:
        1. Configuración de parámetros:
            - Define variables de conexión, parámetros de envío, remitente y destinatario.
            - Permite ajustar el tamaño de lote, fechas, valores declarados, tipos de cuenta, 
              producto, nivel de servicio, estado de la guía, usuario y clave de autenticación.

        2. Obtención de pedidos:
            - Consulta los pedidos facturados y listos para envío desde la base de datos 
              externa usando OPENROWSET.
            - Filtra los pedidos según estado, intentos y fecha de creación.

        3. Determinación de ciudad de destino:
            - Asocia cada pedido con el código de ciudad de destino requerido por Coordinadora, 
              utilizando funciones para normalizar y comparar nombres de ciudades y departamentos.

        4. Generación de XML para el servicio web:
            - Construye el XML SOAP requerido por el servicio de generación de guías de Coordinadora.
            - Incluye todos los datos del remitente, destinatario, detalles del envío y autenticación.
            - Utiliza CTEs y FOR XML PATH para estructurar correctamente el mensaje.

    Notas adicionales:
        - El script está preparado para producción, pero incluye comentarios para cambiar a sandbox.
        - Los parámetros y credenciales deben ser gestionados con seguridad.
        - Es importante validar los datos de entrada y salida para evitar errores en la integración.

    Autor: Juan Camilo Mejía
    Fecha de creación: 8/07/2025
    Última modificación: 16/07/2025
    ------------------------------------------------------------------------------
*/

/*  Configuración de parametros */

DECLARE @conexion VARCHAR(MAX);
DECLARE @base_datos VARCHAR(MAX);

SELECT
    @conexion = cadena_conexion
    ,@base_datos = base_datos
FROM conexiones

/*
    *   GENERAL
*/
DECLARE @batch_size         INT             =   15; --  *   ->  Cuantas guias se traen por petición
DECLARE @fecha              VARCHAR(10)     =   FORMAT(GETDATE(), 'yyyy-MM-dd')
DECLARE @valor_declarado    INT             =   30000;
DECLARE @fecha_inicio       DATETIME        =   '2025-07-09 08:00:00';

/*
    *   Declara una variable para especificar el tipo de código de cuenta para el envío:
    *       1   ->   Cuenta corriente
    *       2   ->   Acuerdo semanal
    *       3   ->   Flete pago
*/
DECLARE @codigo_cuenta  INT             =   1;
    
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
DECLARE @nivel_servicio INT             =   1;
DECLARE @contenido      VARCHAR(255)    =   'confecciones';
DECLARE @observaciones  VARCHAR(255)    =   'THM: TECNOLOGÍA, MODA Y FUNCIONALIDAD';

/*
    *   Declara una variable para especificar el estado para la generación de la guía:
    *       PENDIENTE   ->  Se registra la guia, no se genera el codigo remision ni se genera el PDF.
    *       IMPRESO     ->  Se registra la guia, se genera el codigo remision y el PDF.
*/
DECLARE @estado     VARCHAR(10)     =   'IMPRESO';
DECLARE @usuario    VARCHAR(255)    =   'thermos.ws';
DECLARE @clave      VARCHAR(255)    =   'dcb6f5a49a1fc495015a0864c4287da94c5ace22316115dde1efc0b1d7750e9e';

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
DECLARE @div_destinatario   VARCHAR(255)    =   '01';

/*
    *   DETALLE GUÍA
*/
DECLARE @ubl        INT =   1;
DECLARE @alto       INT =   4;
DECLARE @ancho      INT =   50;
DECLARE @largo      INT =   50;
DECLARE @peso       INT =   3;
DECLARE @unidades   INT =   1;

DECLARE @t430_cm_pv_docto   TABLE   (
    f430_num_docto_referencia   VARCHAR(20)
)

INSERT INTO @t430_cm_pv_docto(f430_num_docto_referencia)
EXEC('
    SELECT
        f430_num_docto_referencia
    FROM OPENROWSET(
        ''SQLNCLI'', 
        ''' + @conexion + ''', 
        ''
            SELECT
                f430_num_docto_referencia
            FROM ' + @base_datos + '.dbo.t430_cm_pv_docto
            WHERE
                f430_id_tipo_docto  =   ''''CPV''''
                AND
                f430_ind_estado =   4
                AND
                f430_ind_facturado  =   1
                AND
                f430_ts >= ''''' + @fecha_inicio + '''''
        ''
    )
');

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
            dbo.fn_RemoveAccentMarks(LOWER(f011_descripcion)) = dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.country')))
            AND 
            (
                -- Caso 1: Bogotá D.C. (ciudad y departamento son Bogotá)
                (
                    (
                        '%' + dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province'))) + '%' LIKE '%cundinamarca%' 
                        OR
                        '%' + dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province'))) + '%' LIKE '%bogota%' 
                    )
                    AND 
                    dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.city'))) LIKE    '%bogota%'
                    AND
                    dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion))   LIKE    '%bogota%'
                    AND
                    dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion))   LIKE    '%bogota%'
                )
                OR 
                -- Caso 2: Provincia es Bogotá pero ciudad NO es Bogotá
                (
                    (
                        '%' + dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province'))) + '%' LIKE '%cundinamarca%' 
                        OR
                        '%' + dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province'))) + '%' LIKE '%bogota%' 
                    )
                    AND 
                    dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.city'))) NOT LIKE 'bogota'
                    AND
                    dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion)) LIKE    '%cundinamarca%'
                    AND
                    dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion)) = dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.city')))
                )
                OR 
                -- Caso 3: Bolívar y Cartagena (caso especial)
                (
                    dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province')))  LIKE    '%bolivar%'
                    AND
                    dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion))   LIKE    '%cartagena%'
                )
                OR
                -- Caso 4: Caso general (otros departamentos)
                (
                    dbo.fn_RemoveAccentMarks(LOWER(f012_descripcion)) = dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province')))
                    AND 
                    (
                        dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.city'))) = dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion))
                        OR 
                        (
                            NOT EXISTS (
                                SELECT 1 FROM locaciones_erp l2
                                WHERE 
                                    dbo.fn_RemoveAccentMarks(LOWER(l2.f011_descripcion))    =   dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.country')))
                                    AND
                                    dbo.fn_RemoveAccentMarks(LOWER(l2.f012_descripcion))    =   dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.province')))
                                    AND
                                    dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.city')))    =   dbo.fn_RemoveAccentMarks(LOWER(l2.f013_descripcion))
                            )
                            AND
                            dbo.fn_RemoveAccentMarks(LOWER(JSON_VALUE(o.orden_obj, '$.shipping_address.city')))    LIKE    '%' + dbo.fn_RemoveAccentMarks(LOWER(f013_descripcion)) + '%'
                        )
                    )
                )
            )
    )
FROM ordenes AS o
    INNER JOIN @t430_cm_pv_docto AS t430 ON t430.f430_num_docto_referencia = o.id_orden
WHERE
    o.id_estado =   4
    AND
    o.intentos  <   3
    AND
    o.fecha_creacion > @fecha_inicio;


WITH XMLNAMESPACES (
    'http://schemas.xmlsoap.org/soap/envelope/'                     AS  soapenv,
    'http://schemas.xmlsoap.org/soap/encoding/'                     AS  soapenc,
/*
    'https://sandbox.coordinadora.com/agw/ws/guias/1.6/server.php'  AS  ser,    --> URL de sandbox 
*/
    'https://guias.coordinadora.com/ws/guias/1.6/server.php'        AS  ser,    --> URL de producción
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
                        ,[codigo_remision]          =   ''
                        ,[fecha]                    =   @fecha
                        ,[id_cliente]               =   @id_cliente
                        ,[id_remitente]             =   0
                        ,[nit_remitente]            =   @nit_remitente
                        ,[nombre_remitente]         =   @nombre_remitente
                        ,[direccion_remitente]      =   @direccion_remitente
                        ,[telefono_remitente]       =   @telefono_remitente
                        ,[ciudad_remitente]         =   @ciudad_remitente
                        ,[nit_destinatario]         =   JSON_VALUE(o.orden_obj, '$.shipping_address.company')
                        ,[div_destinatario]         =   @div_destinatario
                        ,[nombre_destinatario]      =   JSON_VALUE(o.orden_obj, '$.shipping_address.name')
                        ,[direccion_destinatario]   =
                            CONCAT(
                                JSON_VALUE(o.orden_obj, '$.shipping_address.address1')
                                ,' '
                                ,JSON_VALUE(o.orden_obj, '$.shipping_address.address2')
                            )
                        ,[ciudad_destinatario]      =   ISNULL(o.ciudad_destinatario, '00000000')
                        ,[telefono_destinatario]    =   
                            REPLACE(
                                JSON_VALUE(o.orden_obj, '$.shipping_address.phone')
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