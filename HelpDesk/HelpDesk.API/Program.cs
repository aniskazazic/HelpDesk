using FluentValidation;
using HelpDesk.API.Services.AccessManager;
using HelpDesk.Common.Services.CryptoService;
using HelpDesk.Messaging;
using HelpDesk.Model.Requests;
using HelpDesk.Services.Database;
using HelpDesk.Services.Interfaces;
using HelpDesk.Services.Services;
using HelpDesk.Services.Validators;
using Mapster;
using Microsoft.AspNetCore.Authentication;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using System.Text;
using System.Security.Claims;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using HelpDesk.API.Services.CurrentUser;
using HelpDesk.API.Filters;
using HelpDesk.API.Extensions;
using HelpDesk.Services.Database.Seed;

var builder = WebApplication.CreateBuilder(args);

// JWT potpisni kljuc dolazi iz .env (JwtToken__SecretKey) ili User Secrets - nikad iz koda/appsettings-a
var jwtSecretKey = builder.Configuration["JwtToken:SecretKey"];

if (string.IsNullOrWhiteSpace(jwtSecretKey))
{
    throw new InvalidOperationException(
        "JwtToken:SecretKey nije postavljen. Postavi JWT_SECRET_KEY u .env (docker) ili koristi User Secrets (lokalno).");
}

if (jwtSecretKey.Length < 32 && !builder.Environment.IsDevelopment())
{
    throw new InvalidOperationException("JwtToken:SecretKey mora imati najmanje 32 karaktera.");
}


// Add services to the container.
builder.Services.AddScoped<IUserService, UserService>();
builder.Services.AddScoped<IRoleService, RoleService>();
builder.Services.AddScoped<ICategoryService, CategoryService>();
builder.Services.AddScoped<ITicketService, TicketService>();
builder.Services.AddScoped<ITicketCommentService, TicketCommentService>();
builder.Services.AddScoped<ITicketAttachmentService, TicketAttachmentService>();
builder.Services.AddScoped<ITicketHistoryService, TicketHistoryService>();
builder.Services.AddScoped<ICryptoService, CryptoService>();

// RabbitMQ: API ubacuje zahtjeve za mailove u red, a mail servis ih salje (RabbitMq__* u .env/compose)
builder.Services.Configure<RabbitMqPublisherOptions>(builder.Configuration.GetSection("RabbitMq"));
builder.Services.AddSingleton<IMailPublisher, RabbitMqMailPublisher>();

builder.Services.AddScoped<DbSeeder>();
builder.Services.AddScoped<IAccessManager, AccessManager>();
builder.Services.AddScoped<IRefreshTokenService, RefreshTokenService>();
builder.Services.AddScoped<IPasswordResetService, PasswordResetService>();
builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<ICurrentUserService, HelpDesk.API.Services.CurrentUser.CurrentUserService>();


// Validators
builder.Services.AddScoped<IValidator<UserInsertRequest>, UserInsertValidator>();
builder.Services.AddScoped<IValidator<UserUpdateRequest>, UserUpdateValidator>();
builder.Services.AddScoped<IValidator<UserPasswordChangeRequest>, UserPasswordChangeValidator>();
builder.Services.AddScoped<IValidator<ForgotPasswordRequest>, ForgotPasswordValidator>();
builder.Services.AddScoped<IValidator<ResetPasswordRequest>, ResetPasswordValidator>();

builder.Services.AddScoped<IValidator<RoleInsertRequest>, RoleInsertValidator>();
builder.Services.AddScoped<IValidator<RoleUpdateRequest>, RoleUpdateValidator>();

builder.Services.AddScoped<IValidator<CategoryInsertRequest>, CategoryInsertValidator>();
builder.Services.AddScoped<IValidator<CategoryUpdateRequest>, CategoryUpdateValidator>();

builder.Services.AddScoped<IValidator<TicketInsertRequest>, TicketInsertValidator>();
builder.Services.AddScoped<IValidator<TicketUpdateRequest>, TicketUpdateValidator>();
builder.Services.AddScoped<IValidator<TicketAssignRequest>, TicketAssignValidator>();
builder.Services.AddScoped<IValidator<TicketStatusChangeRequest>, TicketStatusChangeValidator>();

builder.Services.AddScoped<IValidator<TicketCommentInsertRequest>, TicketCommentInsertValidator>();
builder.Services.AddScoped<IValidator<TicketCommentUpdateRequest>, TicketCommentUpdateValidator>();

builder.Services.AddControllers();
// Learn more about configuring OpenAPI at https://aka.ms/aspnet/openapi

builder.Services.AddEndpointsApiExplorer();

builder.Services.AddOpenApi();
TypeAdapterConfig.GlobalSettings.Default.IgnoreNullValues(true);
builder.Services.AddMapster();

var connectionString = builder.Configuration.GetConnectionString("HelpDeskConnection");

builder.Services.AddDbContext<HelpDeskContext>(options =>
    options.UseSqlServer(connectionString));


builder.Services.AddAuthentication(options => // dodavanje authentfikacije i autorizacije u projekat
{
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
}).AddJwtBearer(o =>
{
    o.TokenValidationParameters = new TokenValidationParameters
    {
        ValidIssuer = builder.Configuration["JwtToken:Issuer"],
        ValidAudience = builder.Configuration["JwtToken:Audience"],
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(builder.Configuration["JwtToken:SecretKey"] ?? string.Empty)),
        ValidateIssuer = true,
        ValidateAudience = true,
        ValidateLifetime = true,
        ValidateIssuerSigningKey = true,
        ClockSkew = TimeSpan.Zero,
        RoleClaimType = ClaimTypes.Role
    };
});
builder.Services.AddAuthorization();

builder.Services.AddControllers(options =>
{
    options.Filters.Add<ExceptionFilter>();
});

builder.Services.AddSwaggerGen(
    options =>
    {
        options.SwaggerDoc("v1", new Microsoft.OpenApi.Models.OpenApiInfo
        {
            Version = "v1",
            Title = "HelpDesk API",
            Description = "API for ticket management system"
        });

        var xmlFile = $"{System.Reflection.Assembly.GetExecutingAssembly().GetName().Name}.xml";
        var xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFile);
        if (File.Exists(xmlPath))
        {
            options.IncludeXmlComments(xmlPath);
        }

        var jwtSecurityScheme = new OpenApiSecurityScheme
        {
            BearerFormat = "JWT",
            Name = "JWT Authentication",
            In = ParameterLocation.Header,
            Type = SecuritySchemeType.Http,
            Scheme = JwtBearerDefaults.AuthenticationScheme,
            Reference = new OpenApiReference
            {
                Id = JwtBearerDefaults.AuthenticationScheme,
                Type = ReferenceType.SecurityScheme
            }
        };

        options.AddSecurityDefinition(jwtSecurityScheme.Reference.Id, jwtSecurityScheme);
        options.AddSecurityRequirement(new OpenApiSecurityRequirement
                {
                    { jwtSecurityScheme, Array.Empty<string>() }
                });
    });


var app = builder.Build();

// Configure the HTTP request pipeline.
//if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();

    app.UseSwagger();
    app.UseSwaggerUI();
}

//app.UseHttpsRedirection();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

await app.InitializeDatabaseAsync();

app.Run();