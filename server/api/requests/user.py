from dataclasses import dataclass

from server.api.requests.base import ApiReq


@dataclass
class UserUserReq(ApiReq):
    register: bool = False


@dataclass
class UserLoginReq(ApiReq):
    password: str


@dataclass
class UserPasswdReq(ApiReq):
    password: str


@dataclass
class UserListReq(ApiReq):
    allUsers: bool = False


class UserCancelReq(ApiReq): ...
class UserWhoamiReq(ApiReq): ...

