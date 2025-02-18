using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class EspecificacionesProductos
    {
        [Key]
        public int id { get; set; }
        public int id_producto { get; set; }
        public int id_producto_ecommerce { get; set; }
        public string? especificacione_obj { get; set; }
        public bool? sincronizado { get; set; }
        public DateTime? fecha_sincronizacion { get; set; }

        public Productos? Producto { get; set; }
    }
}
