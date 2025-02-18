using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Productos
    {
        [Key]
        public int id { get; set; }
        public int id_tienda { get; set; }
        public Int64 id_producto { get; set; }
        public string? producto_obj { get; set; }
        public bool? sincronizado { get; set; }
        public DateTime? fecha_sincronizacion { get; set; }
        public Tiendas? Tienda { get; set; }
        public List<EspecificacionesProductos> Especificaciones { get; set; } = new();
        public List<Variantes> Variantes { get; set; } = new();
    }
}
