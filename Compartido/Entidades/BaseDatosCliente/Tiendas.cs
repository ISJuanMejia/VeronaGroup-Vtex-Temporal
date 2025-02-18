using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Tiendas
    {
        [Key]
        public int id { get; set; }
        public int id_ecommerce { get; set; }
        public string? descripcion { get; set; }
        public string? direccion { get; set; }
        public string? ciudad { get; set; }
        public string? telefono { get; set; }

        public Ecommerce? Ecommerce { get; set; }
        public List<Ordenes> Ordenes { get; set; } = new();
        public List<Productos> Productos { get; set; } = new();
    }

}
