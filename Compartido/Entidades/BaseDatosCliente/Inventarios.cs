using System.ComponentModel.DataAnnotations;
using System.Numerics;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Inventarios
    {
        [Key]
        public int id { get; set; }
        public string? id_variante { get; set; }
        [MaxLength(20)]
        public string? bodega { get; set; }
        public string? sku_erp { get; set; }
        public string? inventario_obj { get; set; }
        public bool sincronizado { get; set; }
        public DateTime? fecha_sincronizacion { get; set; }

       // public Variantes? Variante { get; set; }
    }
}
