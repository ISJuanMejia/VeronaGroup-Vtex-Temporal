using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class InventarioBodegaEcommerce
    {
        [Key]
        public int id { get; set; }
        public Int64 inventory_item_id { get; set; }
        public Int64 locacion { get; set; }
        public string? descripcion { get; set; }
    }
}
