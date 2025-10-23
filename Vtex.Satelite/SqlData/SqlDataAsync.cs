using Compartido.Entidades.Configuraciones;
using Microsoft.Data.SqlClient;
using System.Data;

namespace Vtex.Satelite.SqlData
{
    public class SqlDataAsync
    {
        public async Task<List<string>> ExecuteQueryAsync(string query, string connectionString)
        {
            try
            {
                using var conn = new SqlConnection(connectionString);
                using var command = conn.CreateCommand();
                command.CommandText = query;
                command.CommandType = CommandType.Text;
                command.CommandTimeout = 120; // Tiempo de espera de 120 segundos

                if (conn.State != ConnectionState.Open)
                {
                    await conn.OpenAsync();
                }

                using var reader = await command.ExecuteReaderAsync();

                var result = new List<string>();

                // Iterar sobre todas las filas y agregar cada columna al resultado
                while (await reader.ReadAsync())
                {
                    result.Add(await reader.GetFieldValueAsync<string>(0));
                }

                return result;
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error ejecutando el query: {ex.Message}");
                throw;
            }
        }
        public async Task<bool> ExecuteNonQueryAsync(string query, string connectionString)
        {
            try
            {
                using var conn = new SqlConnection(connectionString);
                using var command = conn.CreateCommand();
                command.CommandText = query;
                command.CommandType = CommandType.Text;
                command.CommandTimeout = 120; // Tiempo de espera de 120 segundos

                if (conn.State != ConnectionState.Open)
                {
                    await conn.OpenAsync();
                }

                await command.ExecuteNonQueryAsync(); 

                conn.Close();
                return true; 
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error ejecutando el query: {ex.Message}");
                return false; 
            }
        }
        public async Task<DataTable> ExecuteQueryDTAsync(string query, string connectionString)
        {
            var dataTable = new DataTable();
            try
            {
                using var conn = new SqlConnection(connectionString);
                using var command = conn.CreateCommand();
                command.CommandText = query;
                command.CommandType = CommandType.Text;
                command.CommandTimeout = 120; // Tiempo de espera de 120 segundos

                if (conn.State != ConnectionState.Open)
                {
                    await conn.OpenAsync();
                }

                using var reader = await command.ExecuteReaderAsync();
                dataTable.Load(reader);
                conn.Close();
            }
            catch (Exception ex)
            {
                Console.WriteLine($"Error ejecutando el query: {ex.Message}");
                throw;
            }

            return dataTable;
        }

    }
}
