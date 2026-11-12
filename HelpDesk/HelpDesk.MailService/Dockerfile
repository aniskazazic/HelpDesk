# Build context je ROOT repozitorija (folder sa HelpDesk.slnx), vidi docker-compose.yml.

FROM mcr.microsoft.com/dotnet/runtime:9.0 AS base
USER $APP_UID
WORKDIR /app


FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src

# Prvo samo .csproj fajlovi, da se restore kesira
COPY ["HelpDesk.MailService/HelpDesk.MailService.csproj", "HelpDesk.MailService/"]
COPY ["HelpDesk.Messaging/HelpDesk.Messaging.csproj", "HelpDesk.Messaging/"]
RUN dotnet restore "./HelpDesk.MailService/HelpDesk.MailService.csproj"

COPY . .
WORKDIR "/src/HelpDesk.MailService"
RUN dotnet publish "./HelpDesk.MailService.csproj" -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false --no-restore


FROM base AS final
WORKDIR /app
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "HelpDesk.MailService.dll"]
