using HelpDesk.MailService;

var builder = Host.CreateApplicationBuilder(args);

builder.Services.Configure<RabbitMqOptions>(builder.Configuration.GetSection("RabbitMq"));
builder.Services.Configure<SmtpOptions>(builder.Configuration.GetSection("Smtp"));

var rabbit = builder.Configuration.GetSection("RabbitMq").Get<RabbitMqOptions>() ?? new RabbitMqOptions();
if (string.IsNullOrWhiteSpace(rabbit.Username) || string.IsNullOrWhiteSpace(rabbit.Password))
{
    throw new InvalidOperationException(
        "RabbitMq:Username i RabbitMq:Password nisu postavljeni. Postavi RABBITMQ_USER i RABBITMQ_PASSWORD u .env.");
}

builder.Services.AddSingleton<IMailTemplateRenderer, MailTemplateRenderer>();
builder.Services.AddSingleton<IMailSender, SmtpMailSender>();
builder.Services.AddHostedService<MailConsumer>();

await builder.Build().RunAsync();
