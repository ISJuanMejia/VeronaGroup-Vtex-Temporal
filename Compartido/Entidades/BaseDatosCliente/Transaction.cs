using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;

namespace Compartido.Entidades.BaseDatosCliente
{
    [NotMapped]
    public class Transaction
	{
        [Key]
        public int id { get; set; }
        public int id_tipo { get; set; }
        public string? descripcion { get; set; }
        public string? id_processo { get; set; }
		public string? json { get; set; }

    }


}
