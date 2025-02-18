namespace Compartido.Entidades.BaseDatosCliente
{
    public class EspecificacionesVariantes
    {
        public int id { get; set; }
        public int id_variante { get; set; }
        public int id_variante_ecommerce { get; set; }
        public string? especificacion_obj { get; set; }
        public bool? sincronizado { get; set; }
        public DateTime? fecha_sincronizacion { get; set; }

        //public Variantes? Variante { get; set; }
    }
}
