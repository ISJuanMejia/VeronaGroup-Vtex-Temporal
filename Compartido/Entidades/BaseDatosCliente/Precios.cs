using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Precios
    {
        [Key]
        public int id { get; set; }
        public Int64 id_variante { get; set; }
        public string? sku_erp { get; set; }
        public string? precio_obj { get; set; }
        public bool sincronizado { get; set; }
        public DateTime? fecha_sincronizacion { get; set; }

        //public Variantes? Variante { get; set; }
    }
}
