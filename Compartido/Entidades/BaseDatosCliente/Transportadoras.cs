using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class Transportadoras
    {
        [Key]
        public long id { get; set; }
        public string? descripcion { get; set; }

        public List<GuiasTransportadoras> Guias { get; set; } = new();
    }
}
