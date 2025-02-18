using System.ComponentModel.DataAnnotations;

namespace Compartido.Entidades.BaseDatosCliente
{
	public class Conexiones
	{
		[Key]
		public int id { get; set; }
		public string? cliente { get; set; }
        public string? base_datos { get; set; }
        public string? cadena_conexion { get; set; }
	}
}
