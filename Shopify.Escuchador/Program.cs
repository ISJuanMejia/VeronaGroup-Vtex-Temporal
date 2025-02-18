using Compartido.Datos;
using Compartido.UnidadTrabajo;
using Microsoft.EntityFrameworkCore;
using Shopify.Escuchador.Services;
using System.Text.Json.Serialization;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.
builder.Services.AddDbContext<AppDbContext>(x => x.UseSqlServer(Connection.conn));
//builder.Services.AddDbContext<AppDbContext>(x => x.UseSqlServer(builder.Configuration["DefaultConnection"]!));
//builder.Services.AddDbContext<AppDbContext>(x => x.UseSqlServer(Environment.GetEnvironmentVariable("didi")));

builder.Services.AddControllers()
.AddJsonOptions(x => x.JsonSerializerOptions.ReferenceHandler = ReferenceHandler.IgnoreCycles);
builder.Services.AddScoped<UnitOfWork>();
builder.Services.AddControllers();
// Learn more about configuring Swagger/OpenAPI at https://aka.ms/aspnetcore/swashbuckle
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
builder.Services.AddScoped<FileService>();

var app = builder.Build();
string stringConnection=string.Empty;
// Configure the HTTP request pipeline.
//if (app.Environment.IsDevelopment())
//{
//    app.UseSwagger();
//    app.UseSwaggerUI();
//}

app.UseSwagger();
app.UseSwaggerUI();

app.UseHttpsRedirection();

app.UseAuthorization();

app.MapControllers();

app.Run();
