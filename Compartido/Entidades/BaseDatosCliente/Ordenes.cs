using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Ordenes
    {
        [Key]
        public int id { get; set; }
        public int id_ecommerce { get; set; }
        public int id_tienda { get; set; }
        public string? id_orden { get; set; }
        public int? id_estado { get; set; }
        public string? orden_obj { get; set; }
		public int intentos { get; set; }
		public DateTime? fecha_creacion { get; set; }
        public Ecommerce? Ecommerce { get; set; }
        public Tiendas? Tienda { get; set; }
        public EstadosOrdenes? Estado { get; set; }
        public List<GuiasTransportadoras> GuiasTransportadoras { get; set; } = new();
    }
}
