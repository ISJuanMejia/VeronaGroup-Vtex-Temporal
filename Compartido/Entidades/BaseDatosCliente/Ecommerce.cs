using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Ecommerce
    {
        [Key]
        public int id { get; set; }
        public string? descripcion { get; set; }
        //public List<Ordenes> Ordenes { get; set; }

        //public List<Tiendas> Tiendas { get; set; } = new();
    }
}
