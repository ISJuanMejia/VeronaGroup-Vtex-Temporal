using System.Data;

namespace Shopify.Satelite.ERP
{
    public static class Helpers
    {
        public static List<T> ConvertDataTableToModel<T>(DataTable dataTable) where T : class, new()
        {
            var properties = typeof(T).GetProperties();

            return dataTable.AsEnumerable().Select(row =>
            {
                var model = new T();
                properties
                    .Where(property => dataTable.Columns.Contains(property.Name) && row[property.Name] != DBNull.Value)
                    .ToList()
                    .ForEach(property => property.SetValue(model, Convert.ChangeType(row[property.Name], property.PropertyType)));

                return model;
            }).ToList();
        }
    }
}
