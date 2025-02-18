using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class InventarioErp
    {
        [Key]
        public int id { get; set; }
        public string? codigo_barras { get; set; }
        public string? descripcion { get; set; }
        public string? bodega { get; set; }
        public int cantidad { get; set; }
    }
}
