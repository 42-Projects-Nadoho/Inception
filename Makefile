COMPOSE_FILE = srcs/docker-compose.yml
DATA_DIR     = /home/nadoho/data


all: up

up:
	mkdir -p $(DATA_DIR)/mariadb ${DATA_DIR}/wordpress
	docker compose -f $(COMPOSE_FILE) up -d --build

build:
	mkdir -p $(DATA_DIR)/mariadb ${DATA_DIR}/wordpress
	docker compose -f $(COMPOSE_FILE) build

down:
	docker compose -f $(COMPOSE_FILE) down

stop:
	docker compose -f $(COMPOSE_FILE) stop

start:
	docker compose -f $(COMPOSE_FILE) start

logs:
	docker compose -f $(COMPOSE_FILE) logs -f

ps:
	docker compose -f $(COMPOSE_FILE) ps

clean:
	docker compose -f $(COMPOSE_FILE) down -v --remove-orphans

fclean: clean
	docker system prune -af
	sudo rm -rf $(DATA_DIR)

re: fclean up

.PHONY: all up build down stop start logs ps clean fclean re