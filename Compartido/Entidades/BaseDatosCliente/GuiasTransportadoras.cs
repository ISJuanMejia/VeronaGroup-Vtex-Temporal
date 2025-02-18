using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class GuiasTransportadoras
    {
        [Key]
        public int id { get; set; }
        public string? id_orden { get; set; }
        public long id_transportadora { get; set; }
        public string? guia { get; set; }
        public string? guia_obj { get; set; }
        public int intentos { get; set; }
        public DateTime? fecha_creacion { get; set; }

        [ForeignKey("id_orden")]
        public Ordenes? Orden { get; set; }
        public Transportadoras? Transportadora { get; set; }
    }
}
