using Newtonsoft.Json;

namespace Compartido.Entidades.Configuraciones
{
    public class ResponseModel
    {
        [JsonProperty("inventory_level")]
        public InventoryLevel InventoryLevel { get; set; }
    }
    public partial class InventoryLevel
    {
        [JsonProperty("inventory_item_id")]
        public long InventoryItemId { get; set; }

        [JsonProperty("location_id")]
        public long LocationId { get; set; }

        [JsonProperty("available")]
        public long Available { get; set; }

        [JsonProperty("updated_at")]
        public DateTimeOffset UpdatedAt { get; set; }

        [JsonProperty("admin_graphql_api_id")]
        public string AdminGraphqlApiId { get; set; }
    }
}
