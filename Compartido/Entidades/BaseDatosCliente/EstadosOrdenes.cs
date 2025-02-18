using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class EstadosOrdenes
    {
        [Key]
        public int id { get; set; }
        public int id_estado { get; set; }
        public string? descripcion { get; set; }

        public List<Ordenes> Ordenes { get; set; } = new();
    }
}
