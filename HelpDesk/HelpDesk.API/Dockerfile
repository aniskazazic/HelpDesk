# Build context je ROOT repozitorija (folder sa HelpDesk.slnx), vidi docker-compose.yml.
# Stage nazivi (base/build/publish/final) su zadrzani zbog Visual Studio "Container (Dockerfile)" profila.

FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS base
USER $APP_UID
WORKDIR /app
EXPOSE 8080
EXPOSE 8081


FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src

# Prvo samo .csproj fajlovi (svi referencirani projekti), da se restore kesira
COPY ["HelpDesk.API/HelpDesk.API.csproj", "HelpDesk.API/"]
COPY ["HelpDesk.Services/HelpDesk.Services.csproj", "HelpDesk.Services/"]
COPY ["HelpDesk.Model/HelpDesk.Model.csproj", "HelpDesk.Model/"]
COPY ["HelpDesk.Common.Services/HelpDesk.Common.Services.csproj", "HelpDesk.Common.Services/"]
COPY ["HelpDesk.Messaging/HelpDesk.Messaging.csproj", "HelpDesk.Messaging/"]
RUN dotnet restore "./HelpDesk.API/HelpDesk.API.csproj"

COPY . .
WORKDIR "/src/HelpDesk.API"
RUN dotnet build "./HelpDesk.API.csproj" -c $BUILD_CONFIGURATION -o /app/build --no-restore


FROM build AS publish
ARG BUILD_CONFIGURATION=Release
RUN dotnet publish "./HelpDesk.API.csproj" -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false --no-restore


FROM base AS final
WORKDIR /app
COPY --from=publish /app/publish .

# Prilozi tiketa se snimaju u /app/Uploads (AppContext.BaseDirectory/Uploads); aplikacija radi kao non-root,
# pa folder mora postojati i biti u njenom vlasnistvu (named volume preuzima ova prava pri prvom mountu)
USER root
RUN mkdir -p /app/Uploads && chown -R $APP_UID /app/Uploads
USER $APP_UID

ENTRYPOINT ["dotnet", "HelpDesk.API.dll"]
