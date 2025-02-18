using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Variantes
    {
        [Key]
        public int id { get; set; }
        public Int64 id_producto { get; set; }
        public Int64 id_variante { get; set; }
        public string? sku_erp { get; set; }
        public string? variante_obj { get; set; }
        public bool? sincronizado { get; set; }
        public DateTime? fecha_sincronizacion { get; set; }
        [ForeignKey("id_producto")]
        public Productos? Producto { get; set; }
       // public List<EspecificacionesVariantes> Especificaciones { get; set; } = new();
        //public List<Precios> Precios { get; set; } = new();
        //public List<Inventarios> Inventarios { get; set; } = new();
    }
}
