using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
    public class LocacionesErp
    {
        [Key]
        public int id { get; set; }
        public string? f013_id_pais { get; set; }
        public string? f013_id_depto { get; set; }    
        public string? f013_id { get; set; }
        public string? f011_descripcion { get; set; }
        public string? f012_descripcion { get; set; }
        public string? f013_descripcion { get; set; }
    }
}
