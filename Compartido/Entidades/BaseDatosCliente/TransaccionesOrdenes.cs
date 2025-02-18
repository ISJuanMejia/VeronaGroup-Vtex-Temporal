using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class TransaccionesOrdenes
    {
        [Key]
        public int id { get; set; }
        public string? id_orden { get; set; }
        public string? transaccion_obj { get; set; }
    }
}
